#!/bin/bash

code --install-extension ms-toolsai.jupyter
code --install-extension ms-python.python
code --list-extensions | grep -E 'ms-toolsai.jupyter|ms-python.python'

