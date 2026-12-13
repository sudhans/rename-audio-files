#!/bin/bash

 # Create folders
 mkdir -p ~/.local/bin ~/.local/share/nautilus/scripts
 
 # Copy files
 cp 'Rename Audio Files' ~/.local/share/nautilus/scripts
 cp rename.sh ~/.local/bin
 
 # Set Permission
 chmod +x ~/.local/share/nautilus/scripts/'Rename Audio Files'
 chmod +x ~/.local/bin/rename.sh  