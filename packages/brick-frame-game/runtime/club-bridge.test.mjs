import assert from 'node:assert/strict'
import { describe, it } from 'node:test'
import {
  isAllowedClubOrigin,
  normalizeCarriedHash,
  resolveClubParentOrigin,
  setupClubBridge,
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
          type: 'brick-club:carry-build',
          game: 'racer',
          hash: '#b/MYCAR99',
          title: 'Punainen auto',
        },
        origin: 'https://kerhotila.palikkaharrastajat.fi',
      },
    ])
  })
})
