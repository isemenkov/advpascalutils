AdvPascalUtils
==========

AdvPascalUtils is a library of some useful patterns and complex data structures implemented for FreePascal and Delphi.


### Table of contents

  * [Requierements](#requirements)
  * [Installation](#installation)
  * [Usage](#usage)
  * [Tests](#tests)
  * [Benchmarks](#benchmarks)
  * [Data structures](#data-structures)
    * [TActionManager](#tactionmanager)
    * [TEventManager](#teventmanager)



### Requirements

* [Embarcadero (R) Rad Studio](https://www.embarcadero.com)
* [Free Pascal Compiler](http://freepascal.org)
* [Lazarus IDE](http://www.lazarus.freepascal.org/)



Library is tested for 

- Embarcadero (R) Delphi 10.3 on Windows 7 Service Pack 1 (Version 6.1, Build 7601, 64-bit Edition)
- Embarcadero (R) Delphi 11.0 Version 28.0.42600.6491 on Windows 10 (Version 10.0, Build 19042, 64-bit Edition)
- FreePascal Compiler (3.2.0) and Lazarus IDE (2.0.10) on Ubuntu Linux 5.8.0-33-generic x86_64
- FreePascal Compiler (3.2.2) on Arch Linux x86_64



### Installation

Get the sources and add the *source* directory to the project search path. For FPC add the *source* directory to the *fpc.cfg* file.



### Usage

Clone the repository `git clone https://github.com/isemenkov/advpascalutils`.

Add the unit you want to use to the `uses` clause.

Clone with `git clone --recursive` or run `git submodule update --init --recursive`: the library depends on [pascalutils](https://github.com/isemenkov/pascalutils) and [libpasc-algorithms](https://github.com/isemenkov/libpasc-algorithms).



### Tests

```
cd unit-tests
lazbuild advpascalutilstestcase.lpi
./advpascalutilstestcase -a --format=plain
```

The FreePascal test build enables range, overflow and stack checks and `heaptrc`. Every test case fails if it leaves heap memory allocated.



### Benchmarks

```
cd benchmarks
mkdir -p lib
fpc -O3 -Fu../source -Fu../libpasc-algorithms/source -Fu../pascalutils/source -FUlib -FE. advpascalutils_benchmark.lpr
./advpascalutils_benchmark [scale]
```

Prints time, heap allocations per operation and heap bytes left allocated after each benchmark.



### Data structures

#### TActionManager

[TActionManager](https://github.com/isemenkov/advpascalutils/blob/master/source/advutils.action.pas) is advanced version of [TEventManager](https://github.com/isemenkov/advpascalutils/wiki/TEventManager) mechanism for subscribe and fire events.

```pascal
uses
  advutils.action;
  
type
  TActionManager = class
```

- [TActionState](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#tactionstate)
- [TRunStrategy](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#trunstrategy)
- [TFreezeStrategy](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#tfreezestrategy)
- [TAction](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#taction)
- [TActionManager](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#tactionmanager)
  - [TActionCallback](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#tactioncallback)
  - [Register](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#register)
  - [Run](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#run-2)
  - [Freeze](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#freeze-3)
  - [UnFreeze](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#unfreeze-3)
  - [FreezeReset](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#freezereset-3)
  - [IsFreeze](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#isfreeze-3)
  - [Subscribe](https://github.com/isemenkov/advpascalutils/wiki/TActionManager#subscribe)
  - Unsubscribe: remove every subscription of a callback to an action state and free its additional data; safe to call from a running callback
  - Unregister: remove and free an action, notify `ACTION_DELETE` subscribers
  - IsRegistered: check if an action is registered

Registered actions and subscription additional data are owned by the manager. Data passed to `Run` stays owned by the caller.

*More details read on* [wiki page](https://github.com/isemenkov/advpascalutils/wiki/TActionManager).



#### TEventManager

[TEventManager](https://github.com/isemenkov/advpascalutils/blob/master/source/advutils.event.pas) is a implementation of observer pattern. You can subscribe for events  and by using event manager later fire different types of events.

```pascal
uses
  advutils.event;

type
  TEventManager = class
```

- [TEventCallback](https://github.com/isemenkov/advpascalutils/wiki/TEventManager#teventcallback)
- [Create](https://github.com/isemenkov/advpascalutils/wiki/TEventManager#create)
- [Subscribe](https://github.com/isemenkov/advpascalutils/wiki/TEventManager#subscribe)
- [Run](https://github.com/isemenkov/advpascalutils/wiki/TEventManager#run)
- Unsubscribe: remove every subscription of a callback to an event; safe to call from a running callback
- HasSubscribers: check if an event has subscribers

*More details read on* [wiki page](https://github.com/isemenkov/advpascalutils/wiki/TEventManager).

