#!/bin/bash

shopt -s nullglob dotglob
for template in ./*.tftpl; do
  [ -f "$template" ] || continue
  mv "$template" "${template%.tftpl}.tf" || exit
done
for template in ./*.tofutpl; do
  [ -f "$template" ] || continue
  mv "$template" "${template%.tofutpl}.tofu" || exit
done
