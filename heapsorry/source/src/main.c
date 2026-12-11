#define _GNU_SOURCE
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

char num[0x8];

#define MAX_COUNT 0x20
#define MAX_WEIGHT 0x200

unsigned long read_num() {
  puts(">>");
  read(STDIN_FILENO, num, 0x4);
  return atoll(num);
}
struct count {
  void *position;
  size_t weight;
};
struct count COUNT[MAX_COUNT];

void menu() {
  puts ("1.malloc");
  puts ("2.free");
  puts ("3.edit");
  puts("4.show");
}

void
malloc_size ()
{
  puts("Are you looking for a place?");
  unsigned long index = read_num();
  if ((COUNT[index].position) || ((COUNT[index].weight)) ||
      (index > MAX_COUNT)) {
    puts("Okay STOP STOP");
    _exit(0x0);
  }
  puts("You wanna enter the weight");
  unsigned long size = read_num();
  if (size > MAX_WEIGHT) {
    puts("AREN'T YOU AN INTERESTING ONE ");
    _exit(0x0);
  }
  void *pointer = malloc(size);
  COUNT[index].position = pointer;
  COUNT[index].weight = size;
}

void
freesize ()
{
  puts("Are you breaking with yo'r place?");
  unsigned long index = read_num();
  if ((!COUNT[index].position) || (!(COUNT[index].weight)) ||
      (index > MAX_COUNT)) {
    puts("Okay STOP STOP YOU ARE NOT WORTHY OF BRAKING ");
    _exit(0x0);
  }
  free(COUNT[index].position);
}

void
edit ()
{
  puts("Are you breaking with yo'r partner?");
  unsigned long index = read_num();
  if (!COUNT[index].position ||
      (index > MAX_COUNT)) {
    puts("Okay STOP STOP YOU CAN'T FULLFILL");
    _exit(0x0);
  }
  read(STDIN_FILENO, COUNT[index].position, (COUNT[index].weight ));
}

void
show ()
{
  puts ("BOT ALERT LARP ALERT BOT ALERT");
}

int main() {
  setvbuf(stdin, NULL, _IONBF, 0);
  setvbuf(stdout, NULL, _IONBF, 0);
  setvbuf(stderr, NULL, _IONBF, 0);
  puts("Another generic heap challenge; sorry I did not get time for zero "
       "days");

  while (1) {
    menu();
    unsigned choice = read_num();
    if (choice == 0x1)
      malloc_size ();
    if (choice == 0x2)
      freesize ();
    if (choice == 0x3)
      edit ();
    if (choice == 0x4)
      show ();
  }
}
