// exploration only: prints property keys, value classes and counts, never values
#import <Foundation/Foundation.h>
#include <unistd.h>
typedef void* Mgr; typedef void* Src;
extern Mgr NStatManagerCreate(CFAllocatorRef, dispatch_queue_t, void(^)(Src));
extern int NStatManagerAddAllTCP(Mgr); extern int NStatManagerAddAllUDP(Mgr);
extern void NStatSourceSetDescriptionBlock(Src, void(^)(CFDictionaryRef));
extern void NStatSourceSetRemovedBlock(Src, void(^)(void));
extern void NStatManagerQueryAllSourcesDescriptions(Mgr, void(^)(void));
int main(){ @autoreleasepool{
 dispatch_queue_t q=dispatch_queue_create("q",0);
 __block int added=0; NSCountedSet*keys=[NSCountedSet new]; NSCountedSet *prov=[NSCountedSet new]; NSMutableDictionary*cls=[NSMutableDictionary new];
 Mgr m=NStatManagerCreate(NULL,q,^(Src s){added++;
   NStatSourceSetDescriptionBlock(s,^(CFDictionaryRef d){ NSDictionary*x=(__bridge id)d;
     for(NSString*k in x){id v=x[k]; BOOL empty=[v isKindOfClass:NSString.class]&&[v length]==0; [keys addObject:empty?[k stringByAppendingString:@" (empty)"]:k]; cls[k]=NSStringFromClass([v class]);}
     [prov addObject:[NSString stringWithFormat:@"%@ mine=%d",x[@"provider"], 1]]; });
   NStatSourceSetRemovedBlock(s,^{});
 });
 printf("mgr %p tcp %d udp %d\n",m,NStatManagerAddAllTCP(m),NStatManagerAddAllUDP(m));
 usleep(700000);
 dispatch_semaphore_t sem=dispatch_semaphore_create(0);
 NStatManagerQueryAllSourcesDescriptions(m,^{dispatch_semaphore_signal(sem);});
 long r=dispatch_semaphore_wait(sem,dispatch_time(DISPATCH_TIME_NOW,3e9));
 dispatch_sync(q,^{printf("wait %ld added %d\n",r,added);
 for(NSString*p in prov)printf("prov %s %lu\n",p.UTF8String,[prov countForObject:p]);
 for(NSString*k in [keys.allObjects sortedArrayUsingSelector:@selector(compare:)])printf("  %-40s %4lu %s\n",k.UTF8String,[keys countForObject:k],[cls[k] UTF8String]);});
}}
