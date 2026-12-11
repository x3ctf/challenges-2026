// in container: gcc -O0 -fPIE -pie -fstack-protector-strong -Wl,-z,relro,-z,now -o rose main.c
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define AD_COUNT 8

typedef struct packet {
    time_t timestamp;
    char* content;
    size_t content_len;
    struct packet* next;
} packet_t;

typedef struct ad {
    time_t start;
    time_t end;
    char* name;
    size_t name_size;
    char* timezone;
    size_t timezone_size;
    packet_t* netlogs;
    uint seccount[60];
} ad_t; 

int add_ad(ad_t** ads) {
    for (int i = 0; i < AD_COUNT; i++) {
        if (ads[i] == NULL) {
            ads[i] = malloc(sizeof(ad_t));
            ad_t* ad = ads[i];
            ad->name = NULL;
            printf("Enter A/D name: ");
            getline(&ad->name, &ad->name_size, stdin);
            ad->name[strcspn(ad->name, "\n")] = '\0';
            printf("Enter A/D start epoch: ");
            scanf("%zu", &ad->start);
            getchar();
            printf("Enter A/D end epoch: ");
            scanf("%zu", &ad->end);
            getchar();
            printf("Enter A/D timezone: ");
            ad->timezone = NULL;
            getline(&ad->timezone, &ad->timezone_size, stdin);
            ad->timezone[strcspn(ad->timezone, "\n")] = '\0';
            ad->netlogs = NULL;
            return i;
        }
    }
    puts("No A/D slots available!");
    return -1;
}

void add_packet_with_time(ad_t* ad, time_t the_time) {
    packet_t* packet = malloc(sizeof(packet_t));
    packet->timestamp = the_time;
    packet->next = NULL;
    printf("Packet content size: ");
    scanf("%zu", &packet->content_len);
    getchar();
    packet->content = malloc(packet->content_len);
    printf("Packet content: ");
    fread(packet->content, 1, packet->content_len, stdin);
    if (ad->netlogs == NULL) {
        ad->netlogs = packet;
    } else {
        packet_t* tail;
        for (tail = ad->netlogs; tail->next != NULL; tail = tail->next) {}
        tail->next = packet;
    }
    struct tm tm;
    localtime_r(&the_time, &tm);
    ad->seccount[tm.tm_sec]++;
}

void add_packet_now(ad_t* ad) {
    time_t curr_time = time(NULL);
    add_packet_with_time(ad, curr_time);
}
void add_packet(ad_t* ad) {
    time_t pack_time = 0;
    printf("Packet epoch timestamp: ");
    scanf("%zu", &pack_time);
    getchar();
    add_packet_with_time(ad, pack_time);
}

void show_packets(ad_t* ad) {
    int i = 0;
    for (packet_t* pack = ad->netlogs; pack != NULL; pack = pack->next) {
        printf("- Packet %d @ %zu:\n", i, pack->timestamp);
        fwrite(pack->content, 1, pack->content_len, stdout);
        if (pack->next) {
            puts("-------");
        } else {
            puts("");
        }
        i++;
    }
}

typedef struct ord_uint {
    int pos;
    uint val;
} ord_uint_t;

int uicmp(const void* a, const void* b) {
    uint ia = *(uint*)a;
    uint ib = *(uint*)b;
    return (ia > ib) - (ia < ib);
}
int rev_ouicmp(const void* a, const void* b) {
    ord_uint_t ia = *(ord_uint_t*)a;
    ord_uint_t ib = *(ord_uint_t*)b;
    return (ia.val < ib.val) - (ia.val > ib.val);
}

void analyse_packets(ad_t* ad) {
    ord_uint_t secs[60];
    for (int i = 0; i < 60; i++) {
        secs[i] = (ord_uint_t) { .pos = i, .val = ad->seccount[i] };
    }
    qsort(secs, 60, sizeof(ord_uint_t), rev_ouicmp);
    ulong sum = 0;
    for (int i = 0; i < 60; i++) {
        sum += secs[i].val;
    }
    if (sum == 0) {
        puts("No packets logged.");
        return;
    }
    printf("Total packets: %lu\n"
           "Top packet timings:\n"
           " 1) +%ds (%d%%)\n"
           " 2) +%ds (%d%%)\n"
           " 3) +%ds (%d%%)\n", sum,
           secs[0].pos, ((int)((secs[0].val*100)/sum)),
           secs[1].pos, ((int)((secs[1].val*100)/sum)),
           secs[2].pos, ((int)((secs[2].val*100)/sum))
    );
}

void delete_packet(ad_t* ad) {
    uint choice = 0;
    printf("Packet index: ");
    scanf("%u", &choice);
    getchar();
    if (choice == 0) {
        packet_t* to_delete = ad->netlogs;
        if (to_delete == NULL) {
            puts("Invalid packet index.");
            return;
        }
        struct tm tm;
        localtime_r(&to_delete->timestamp, &tm);
        ad->seccount[tm.tm_sec]--;
        ad->netlogs = ad->netlogs->next;
        free(to_delete->content);
        free(to_delete);
        return;
    }
    packet_t* prev_pack;
    packet_t* pack = ad->netlogs;
    for (; choice > 0; choice--) {
        prev_pack = pack;
        pack = pack->next;
        if (pack == NULL) {
            puts("Invalid packet index.");
            return;
        }
    }
    prev_pack->next = pack->next;
    struct tm tm;
    localtime_r(&pack->timestamp, &tm);
    ad->seccount[tm.tm_sec]--;
    free(pack->content);
    free(pack);
}

void adloop_banner(ad_t* ad) {
    printf("- Rose - %s Analysis -\n"
           " 0) Add packet at current timestamp\n"
           " 1) Add packet with defined timestamp\n"
           " 2) Show all logged packets\n"
           " 3) Show suspicious timing statistics\n"
           " 4) Delete a packet\n"
           " 5) Change A/D name\n"
           " 9) Return to main menu\n"
           "> ", ad->name);
}

int ad_loop(ad_t* ad) {
    setenv("TZ", ad->timezone, 1);
    while (1) {
        int choice;
        adloop_banner(ad);
        scanf("%d", &choice);
        getchar();
        switch (choice) {
            case 0: // add packet with current timestamp
                add_packet_now(ad);
                break;
            case 1: // add packet with known timestamp
                add_packet(ad);
                break;
            case 2: // show packets
                show_packets(ad);
                break;
            case 3: // analyse packets
                analyse_packets(ad);
                break;
            case 4: // delete packet
                delete_packet(ad);
                break;
            case 5: // change name
                printf("New A/D name: ");
                getline(&ad->name, &ad->name_size, stdin);
                ad->name[strcspn(ad->name, "\n")] = '\0';
                break;
            case 9: // exit ad info
                unsetenv("TZ");
                return 0;
            default:
                puts("Unknown option.");
        }
    }   
}

void mainloop_banner() {
    printf("- Rose, the Blazingly Fast Next-Gen Traffic Analysis Tool -\n"
         "0) Add a new A/D\n"
         "1) List active A/Ds\n"
         "2) Enter A/D Analysis\n"
         "9) Exit\n"
         "> ");
}

int main(int argc, char** argv) {
    setbuf(stdin, NULL);
    setbuf(stdout, NULL);
    setbuf(stderr, NULL);

    ad_t* ads[AD_COUNT] = {0};

    while (1) {
        int choice;
        mainloop_banner();
        scanf("%d", &choice);
        getchar();

        switch (choice) {
            case 0: // add ad
                add_ad(ads);
                break;
            case 1: // list ads
                for (int i = 0; i < AD_COUNT; i++) {
                    if (ads[i] == NULL) {
                        printf(" %d: empty\n", i);
                        continue;
                    }
                    printf(" %d: '%s' (from epoch %ld-%ld)\n", i, ads[i]->name, ads[i]->start, ads[i]->end);
                } 
                break;
            case 2: // edit ad
                printf("Select A/D by index: ");
                scanf("%d", &choice);
                getchar();
                if (choice < 0 || choice >= AD_COUNT) {
                    puts("Invalid A/D index.");
                    break;
                }
                if (ads[choice] == NULL) {
                    printf("No A/D at index %d.\n", choice); 
                    break;
                }
                ad_loop(ads[choice]);
                break;
            case 9: // exit
                return 0;
            default:
                puts("Unknown option.");
                break;
        }
    }

    return 0;
}
