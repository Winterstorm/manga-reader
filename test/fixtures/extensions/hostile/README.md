# Hostile extensions

One file per attack. Each is the smallest program that performs exactly one
kind of misbehaviour, so that when the containment suite fails it names the
mechanism that broke rather than "something went wrong".

These are not edge cases. The app executes third-party JavaScript fetched
from a URL the user typed in, which makes every one of these a thing that
will eventually arrive on purpose.
