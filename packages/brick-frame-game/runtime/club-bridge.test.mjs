import assert from 'node:assert/strict'
import { describe, it } from 'node:test'
import {
  CLUB_CARRY_BUILD_TYPE,
  CLUB_SESSION_STATE_TYPE,
  CLUB_VISITOR_CONTEXT_TYPE,
  extractClubVisitorContext,
  isAllowedClubOrigin,
  normalizeCarriedHash,
  postCarryBuildToClub,
  postClubSessionState,
  readClubVisitorFromUrl,
  resolveClubParentOrigin,
  setupClubBridge,
  setupClubVisitorListener,
} from './club-bridge.js'

describe('club-bridge', () => {
  it('allows palikkaharrastajat.fi HTTPS origins and localhost HTTP origins', () => {
    assert.equal(isAllowedClubOrigin('https://kerhotila.palikkaharrastajat.fi'), true)
    assert.equal(isAllowedClubOrigin('https://palikkaharrastajat.fi'), true)
    assert.equal(isAllowedClubOrigin('http://localhost:4179'), true)
    assert.equal(isAllowedClubOrigin('http://127.0.0.1:5179'), true)
    assert.equal(isAllowedClubOrigin('http://kerhotila.palikkaharrastajat.fi'), false)
    assert.equal(isAllowedClubOrigin('https://evil.example.com'), false)
    assert.equal(isAllowedClubOrigin('https://palikkaharrastajat.fi.evil.com'), false)
    assert.equal(isAllowedClubOrigin(''), false)
  })

  it('normalizes #b/... hashes from bare, map-prefixed, and build-prefixed fragments', () => {
    assert.equal(normalizeCarriedHash('#b/abc123'), '#b/abc123')
    assert.equal(normalizeCarriedHash('b/xyz_9'), '#b/xyz_9')
    assert.equal(normalizeCarriedHash('#map=summer-1&b/car42'), '#b/car42')
    assert.equal(normalizeCarriedHash('#build&b/ship7'), '#b/ship7')
    assert.equal(normalizeCarriedHash('#b/'), null)
    assert.equal(normalizeCarriedHash('#map=only'), null)
    assert.equal(normalizeCarriedHash(''), null)
  })

  it('resolves parent origin from referrer, localhost fallback, or default club origin', () => {
    assert.equal(
      resolveClubParentOrigin(
        { location: { hostname: 'pienajot.palikkaharrastajat.fi' } },
        { referrer: 'https://kerhotila.palikkaharrastajat.fi/?room=arcade' },
      ),
      'https://kerhotila.palikkaharrastajat.fi',
    )
    assert.equal(
      resolveClubParentOrigin(
        { location: { hostname: '127.0.0.1' } },
        { referrer: '' },
      ),
      '*',
    )
    assert.equal(
      resolveClubParentOrigin(
        { location: { hostname: 'pienajot.palikkaharrastajat.fi' } },
        { referrer: 'https://unknown.example.com/' },
      ),
      'https://kerhotila.palikkaharrastajat.fi',
    )
  })

  it('does nothing when not embedded in an iframe', () => {
    let called = false
    let handler = null
    const ports = {
      carryBuildToClub: {
        subscribe: (fn) => {
          handler = fn
        },
      },
    }
    const win = {
      location: { hostname: 'localhost' },
      postMessage: () => {
        called = true
      },
    }
    win.parent = win
    setupClubBridge(ports, { win, doc: { referrer: '' } })
    handler({ game: 'racer', hash: '#b/abc', title: 'Car' })
    assert.equal(called, false)
  })

  it('posts normalized carry-build message to parent window when embedded', () => {
    const sent = []
    let handler = null
    const ports = {
      carryBuildToClub: {
        subscribe: (fn) => {
          handler = fn
        },
      },
    }
    const win = {
      location: { hostname: 'pienajot.palikkaharrastajat.fi' },
      parent: {
        postMessage: (msg, origin) => sent.push({ msg, origin }),
      },
    }
    setupClubBridge(ports, {
      win,
      doc: { referrer: 'https://kerhotila.palikkaharrastajat.fi/' },
    })

    handler({ game: 'racer', hash: '#map=abc&b/MYCAR99', title: '  Punainen auto  ' })
    handler({ game: 'unknown', hash: '#b/NOPE', title: 'Ignored' })
    handler({ game: 'sails', hash: '#invalid', title: 'Ignored' })

    assert.deepEqual(sent, [
      {
        msg: {
          type: CLUB_CARRY_BUILD_TYPE,
          game: 'racer',
          hash: '#b/MYCAR99',
          title: 'Punainen auto',
        },
        origin: 'https://kerhotila.palikkaharrastajat.fi',
      },
    ])
  })

  it('supports standalone postCarryBuildToClub for brick-play builds', () => {
    const sent = []
    const win = {
      location: { hostname: 'rakenna.palikkaharrastajat.fi' },
      parent: {
        postMessage: (msg, origin) => sent.push({ msg, origin }),
      },
    }
    const ok = postCarryBuildToClub(
      { game: 'play', hash: '#b/PLAY123', title: 'Rakennelma' },
      { win, doc: { referrer: 'https://kerhotila.palikkaharrastajat.fi/' } },
    )
    assert.equal(ok, true)
    assert.deepEqual(sent[0].msg, {
      type: CLUB_CARRY_BUILD_TYPE,
      game: 'play',
      hash: '#b/PLAY123',
      title: 'Rakennelma',
    })
  })

  it('posts validated session-state messages for active and inactive live rooms', () => {
    const sent = []
    const win = {
      location: { hostname: 'ohoi.palikkaharrastajat.fi' },
      parent: {
        postMessage: (msg, origin) => sent.push({ msg, origin }),
      },
    }
    const doc = { referrer: 'https://kerhotila.palikkaharrastajat.fi/' }

    assert.equal(
      postClubSessionState({ game: 'sails', active: true, kind: 'room', code: 'ab12cd' }, { win, doc }),
      true,
    )
    assert.equal(
      postClubSessionState(
        { game: 'play', active: true, kind: 'competition', code: 'kisa99', hash: '#/game/KISA99' },
        { win, doc },
      ),
      true,
    )
    assert.equal(
      postClubSessionState({ game: 'sails', active: false }, { win, doc }),
      true,
    )
    assert.equal(
      postClubSessionState({ game: 'sails', active: true, kind: 'room', code: '!' }, { win, doc }),
      false,
    )

    assert.deepEqual(
      sent.map((entry) => entry.msg),
      [
        {
          type: CLUB_SESSION_STATE_TYPE,
          game: 'sails',
          active: true,
          kind: 'room',
          code: 'AB12CD',
          hash: '#room=AB12CD',
        },
        {
          type: CLUB_SESSION_STATE_TYPE,
          game: 'play',
          active: true,
          kind: 'competition',
          code: 'KISA99',
          hash: '#/game/KISA99',
        },
        {
          type: CLUB_SESSION_STATE_TYPE,
          game: 'sails',
          active: false,
          kind: '',
          code: '',
          hash: '',
        },
      ],
    )
  })

  it('reads and validates visitor context from URL params and parent messages', () => {
    assert.deepEqual(
      readClubVisitorFromUrl({
        location: { search: '?embed=club&name=Matti%20Meik%C3%A4l%C3%A4inen&lang=fi' },
      }),
      { embedded: true, name: 'Matti Meikäläinen', lang: 'fi' },
    )

    assert.deepEqual(
      extractClubVisitorContext({
        origin: 'https://kerhotila.palikkaharrastajat.fi',
        data: { type: CLUB_VISITOR_CONTEXT_TYPE, name: '  Liisa  ', lang: 'fi', isMember: true },
      }),
      { name: 'Liisa', lang: 'fi', isMember: true },
    )
    assert.equal(
      extractClubVisitorContext({
        origin: 'https://evil.example.com',
        data: { type: CLUB_VISITOR_CONTEXT_TYPE, name: 'Spoof', lang: 'fi' },
      }),
      null,
    )

    const received = []
    let listener = null
    const win = {
      location: { search: '?embed=club&name=Alku&lang=fi' },
      addEventListener: (_type, fn) => {
        listener = fn
      },
      removeEventListener: () => {
        listener = null
      },
    }
    const stop = setupClubVisitorListener((ctx) => received.push(ctx), { win })
    listener({
      origin: 'https://kerhotila.palikkaharrastajat.fi',
      data: { type: CLUB_VISITOR_CONTEXT_TYPE, name: 'Uusi', lang: 'fi', isMember: true },
    })
    stop()
    assert.deepEqual(received, [
      { name: 'Alku', lang: 'fi', isMember: false },
      { name: 'Uusi', lang: 'fi', isMember: true },
    ])
  })
})
