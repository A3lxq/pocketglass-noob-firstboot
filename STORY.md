# Case File 1: First Boot

Driftwood Pay is three weeks from a public beta and the mobile team
is out of runway for "polish." The Android client talks to the
backend with an API key -- fine for an internal demo, the plan was
always to swap it for real OAuth before anyone outside the company
touched it. The beta shipped anyway. The key is still sitting in the
resource table of every APK anyone downloads from the public beta
page, in plain text, exactly where `apktool` looks first.

Whoever finds it doesn't even need to touch a disassembler. It's
sitting right there once the archive is opened -- not even pneumatic-
obfuscated, not even moved out of the obvious resource file it
started in. And it's not the only one left in that same table.
