#!/bin/bash

curl -fsSL https://install.julialang.org | sh

julia -e 'println("Julia ", VERSION)'
