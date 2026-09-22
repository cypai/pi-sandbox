#!/usr/bin/env bash

echo 0000:09:00.0 | sudo tee /sys/bus/pci/drivers/vfio-pci/unbind
echo 0000:09:00.1 | sudo tee /sys/bus/pci/drivers/vfio-pci/unbind

echo 0000:09:00.0 | sudo tee /sys/bus/pci/drivers/nvidia/bind
echo 0000:09:00.1 | sudo tee /sys/bus/pci/drivers/snd_hda_intel/bind
