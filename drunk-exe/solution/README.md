## Solution
I'll be surprised if you manage to run this binary. But, if you do somehow, it'll just print out the flag.

Otherwise:

1. Locate init functions (`entry` => `runtime.main`, loops over modules and their lists of init functions, the last module is `main`;)
2. Rev/simulate execution/etc to figure out the eventual values of all 16 seed values
3. Rev/simulate `main.main` to get flag that would be printed out