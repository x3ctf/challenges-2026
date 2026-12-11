#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <SPI.h>
#include <Wire.h>

#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET -1
#define OLED_ADDR 0x3D

Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);
const SPISettings settings(1000000, MSBFIRST, SPI_MODE0);

const int CHAR_W = 6;
const int CHAR_H = 8;
const int COLS = SCREEN_WIDTH / CHAR_W;
const int ROWS = SCREEN_HEIGHT / CHAR_H;

const unsigned long BLINK_MS = 200;

char screen[ROWS * COLS];
int curRow = 0, curCol = 0;
bool cursorOn = true;
bool dirty = true;
unsigned long lastToggle = 0;

void newLine() {
  curCol = 0;
  if (curRow < ROWS - 1) {
    curRow++;
  } else {
    memmove(screen, screen + COLS, (ROWS - 1) * COLS);
    memset(screen + (ROWS - 1) * COLS, ' ', COLS);
  }
}

void termClear() {
  memset(screen, ' ', sizeof screen);
  curRow = curCol = 0;
  dirty = true;
}

void termWrite(uint8_t c) {
  if (c == '\r')
    return;

  if (c == '\n') {
    newLine();
  } else if (c == '\b') {
    if (curCol > 0) {
      curCol--;
    } else if (curRow > 0) {
      curRow--;
      curCol = COLS - 1;
    }
    screen[curRow * COLS + curCol] = ' ';
  } else if (c >= 0x20) {
    screen[curRow * COLS + curCol] = c;
    if (++curCol >= COLS)
      newLine();
  }

  cursorOn = true;
  lastToggle = millis();
  dirty = true;
}

void termPrint(const char *s) {
  while (*s)
    termWrite(*s++);
}

void termRender() {
  for (int r = 0; r < ROWS; r++) {
    for (int c = 0; c < COLS; c++) {
      bool inv = cursorOn && r == curRow && c == curCol;
      display.drawChar(c * CHAR_W, r * CHAR_H,
                       (unsigned char)screen[r * COLS + c],
                       inv ? SSD1306_BLACK : SSD1306_WHITE,
                       inv ? SSD1306_WHITE : SSD1306_BLACK, 1);
    }
  }
  display.display();
  dirty = false;
}

void updateCursor() {
  if (millis() - lastToggle >= BLINK_MS) {
    lastToggle = millis();
    cursorOn = !cursorOn;
    dirty = true;
  }
}

// ---------- line input ----------

const char PROMPT[] = "> ";
const uint8_t LINE_MAX = 72;
char line[LINE_MAX + 1];
char password[LINE_MAX];
uint8_t lineLen = 0;

int str_prefix(const char *str, const char *prefix) {
  return memcmp(str, prefix, strlen(prefix));
}

byte sim_lut(int index) {
  SPI.beginTransaction(settings);
  SPI.transfer(index);
  delay(10);
  byte received = SPI.transfer(0);
  SPI.endTransaction();
  delay(20);

  return received;
}

uint8_t rol8(uint8_t x, uint8_t r) {
  r &= 7;
  return (uint8_t)((x << r) | (x >> ((8 - r) & 7)));
}

uint8_t scrambled[] = {<scrambled_password>};
uint8_t password_length = <password_length>;

int check_flag(char *flag) {
  int n = strlen(flag);

  if (password_length != n) {
    // Serial.println("wrong length");
    return 0;
  }

  uint8_t prev = 0x42;
  for (int i = 0; i < n; i++) {
    uint8_t k = sim_lut(prev + i);
    uint8_t r = sim_lut(prev ^ i ^ 0x5A) & 7;
    uint8_t b = rol8(flag[i] ^ k, r);
    flag[i] = b;
    prev = b;
  }

  int correct = 1;
  for (int i = 0; i < n; i++) {
    if ((uint8_t)flag[i] != (uint8_t)scrambled[i])
      correct = 0;

    /*Serial.print("res: ");
    Serial.print((uint8_t)(flag[i]));
    Serial.print(" ");
    Serial.print((uint8_t)flag[i] != (uint8_t)scrambled[i]);
    Serial.print(" ");
    Serial.println((uint8_t)(scrambled[i]));*/
  }

  return correct;
}

void handleLine(const char *cmd) {
  if (strcmp(cmd, "clear") == 0) {
    termClear();
  } else if (str_prefix(cmd, "check ") == 0) {
    strcpy(password, &cmd[6]);
    if (check_flag(password)) {
      termPrint("password correct!\n");
      Serial.print("password '");
      Serial.print(&cmd[6]);
      Serial.println("' correct!");
    } else {
      termPrint("password wrong!\n");
    }
  } else if (strcmp(cmd, "help") == 0) {
    termPrint("help: prints this msg\n");
    termPrint("clear: clear terminal\n");
    termPrint("check <pw>: check it\n");
  } else if (*cmd) {
    termPrint("you typed: ");
    termPrint(cmd);
    termWrite('\n');
  }
}

void handleKey(uint8_t c) {
  if (c == '\n') {
    termWrite('\n');
    line[lineLen] = '\0';
    handleLine(line);
    lineLen = 0;
    termPrint(PROMPT);
  } else if (c == '\b' || c == 0x7F) {
    if (lineLen > 0) {
      lineLen--;
      termWrite('\b');
    }
  } else if (c >= 0x20 && c < 0x7F) {
    if (lineLen < LINE_MAX) {
      line[lineLen++] = c;
      termWrite(c);
    }
  }
}

void setup() {
  __malloc_heap_start = (char *)0x0900; // just past the 328P's RAMEND
  __malloc_heap_end = (char *)0x20FF;   // top of the 8 KB sim memory

  Serial.begin(115200);

  // Serial.println("start");

  if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR)) {
    Serial.println("failed to init display");
    for (;;)
      ;
  }

  // Serial.println("display init");

  Serial.println("Did you really expect to see debug output here?");

  display.clearDisplay();
  termClear();

  termPrint(PROMPT);

  SPI.begin();
}

void loop() {
  while (Serial.available()) {
    handleKey(Serial.read());
  }

  updateCursor();
  if (dirty)
    termRender();
}