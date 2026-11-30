from client.scope import Scope

class MainPage():
    _scope : Scope

    def __init__(self, scope : Scope):
        self._scope = scope

    def run(self):
        pass