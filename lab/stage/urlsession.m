#import <Foundation/Foundation.h>
#include <unistd.h>
@interface D:NSObject<NSURLSessionTaskDelegate>@end
@implementation D
-(void)URLSession:(NSURLSession*)s task:(NSURLSessionTask*)t didFinishCollectingMetrics:(NSURLSessionTaskMetrics*)m{fprintf(stderr,"proto %s\n",[[m.transactionMetrics.lastObject networkProtocolName] UTF8String]);}
@end
int main(int c,char**v){@autoreleasepool{
 NSURLSession*s=[NSURLSession sessionWithConfiguration:NSURLSessionConfiguration.ephemeralSessionConfiguration delegate:[D new] delegateQueue:nil];
 for(int i=0;i<2;i++){NSMutableURLRequest*r=[NSMutableURLRequest requestWithURL:[NSURL URLWithString:@(v[1])]]; r.assumesHTTP3Capable=c>2;
 [[s dataTaskWithRequest:r completionHandler:^(NSData*d,NSURLResponse*x,NSError*e){fprintf(stderr,"done %ld %s\n",(long)[(id)x statusCode],e.domain.UTF8String?:"");}] resume]; sleep(2);}
 sleep(6);}}
