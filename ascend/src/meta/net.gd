extends Node
## Autoload "Net": the game's server. Everything here may fail and nothing in the game waits for it: without a connection the game
## is whole, only the ranking is empty and the account stays on this phone.

signal changed                              # logged in or out, synced, or the server came or went


## A run has ended (Director): its score goes to the ranking when there is a server to take it.
func run_over(_res: Dictionary) -> void:
	pass
