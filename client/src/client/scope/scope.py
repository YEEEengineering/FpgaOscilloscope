
from client.link import Link

class Scope():
    _link : Link

    def __init__(self, link: Link):
        self._link = link

    def start(self):
        pass