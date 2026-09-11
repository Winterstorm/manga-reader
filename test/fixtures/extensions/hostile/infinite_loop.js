// The simplest denial of service: never return. Nothing but an interrupt
// handler running inside the engine can stop this.
while (true) {}
