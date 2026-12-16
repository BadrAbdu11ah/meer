import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/chat/logic/chat_stream_coordinator.dart';

void main() {
  group('ChatStreamCoordinator', () {
    late ChatStreamCoordinator coordinator;

    setUp(() {
      coordinator = ChatStreamCoordinator();
    });

    test('subscribes to stream and forwards events with generation', () async {
      final controller = StreamController<ChatStreamEvent>();
      final event = ChatStreamEvent(
        conversationId: 42,
        type: 'message',
      );

      final received = Completer<void>();
      ChatStreamEvent? receivedEvent;
      int? receivedGeneration;

      final generation = coordinator.subscribe(
        createStream: () => controller.stream,
        onEvent: (event, eventGeneration) {
          receivedEvent = event;
          receivedGeneration = eventGeneration;
          received.complete();
        },
        onError: (_, _, _) {},
      );

      expect(generation, 1);
      expect(coordinator.generation, generation);
      expect(coordinator.isCurrent(generation), isTrue);

      controller.add(event);
      await received.future;

      expect(receivedEvent, same(event));
      expect(receivedGeneration, generation);

      await coordinator.cancel();
      await controller.close();
    });

    test('rejects a second subscription while one is active', () async {
      final controller = StreamController<ChatStreamEvent>();

      coordinator.subscribe(
        createStream: () => controller.stream,
        onEvent: (_, _) {},
        onError: (_, _, _) {},
      );

      expect(
        () => coordinator.subscribe(
          createStream: () => const Stream<ChatStreamEvent>.empty(),
          onEvent: (_, _) {},
          onError: (_, _, _) {},
        ),
        throwsA(isA<StateError>()),
      );

      await coordinator.cancel();
      await controller.close();
    });

    test('cancel invalidates generation immediately', () async {
      final cancellationCompleter = Completer<void>();
      final controller = StreamController<ChatStreamEvent>(
        onCancel: () => cancellationCompleter.future,
      );

      var eventReceived = false;

      final generation = coordinator.subscribe(
        createStream: () => controller.stream,
        onEvent: (_, _) {
          eventReceived = true;
        },
        onError: (_, _, _) {},
      );

      final cancellation = coordinator.cancel();

      // Generation must become invalid before cancellation completes.
      expect(coordinator.generation, generation + 1);
      expect(coordinator.isCurrent(generation), isFalse);

      cancellationCompleter.complete();
      await cancellation;

      await controller.close();
      expect(eventReceived, isFalse);
    });

    test(
      'forwards stream errors to onError with the current generation',
      () async {
        final controller = StreamController<ChatStreamEvent>();
        final error = StateError('connection lost');
        final stackTrace = StackTrace.current;

        final receivedError = Completer<(Object, StackTrace, int)>();

        final generation = coordinator.subscribe(
          createStream: () => controller.stream,
          onEvent: (_, _) {},
          onError: (error, stackTrace, errorGeneration) {
            receivedError.complete(
              (error, stackTrace, errorGeneration),
            );
          },
        );

        controller.addError(error, stackTrace);

        final result = await receivedError.future;

        expect(result.$1, same(error));
        expect(result.$2, same(stackTrace));
        expect(result.$3, generation);

        await coordinator.cancel();
        await controller.close();
      },
    );

    test('forwards synchronous errors thrown by createStream', () async {
      final error = StateError('stream creation failed');

      final receivedError = Completer<(Object, StackTrace, int)>();

      final generation = coordinator.subscribe(
        createStream: () => throw error,
        onEvent: (_, _) {},
        onError: (error, stackTrace, errorGeneration) {
          receivedError.complete(
            (error, stackTrace, errorGeneration),
          );
        },
      );

      final result = await receivedError.future;

      expect(result.$1, same(error));
      expect(result.$3, generation);
      expect(coordinator.isCurrent(generation), isTrue);

      await coordinator.cancel();
    });

    test(
      'dispose invalidates generation and prevents new subscriptions',
      () async {
        final cancellationCompleter = Completer<void>();
        final controller = StreamController<ChatStreamEvent>(
          onCancel: () => cancellationCompleter.future,
        );

        final generation = coordinator.subscribe(
          createStream: () => controller.stream,
          onEvent: (_, _) {},
          onError: (_, _, _) {},
        );

        final disposal = coordinator.dispose();

        expect(coordinator.generation, generation + 1);
        expect(coordinator.isCurrent(generation), isFalse);

        expect(
          () => coordinator.subscribe(
            createStream: () => const Stream<ChatStreamEvent>.empty(),
            onEvent: (_, _) {},
            onError: (_, _, _) {},
          ),
          throwsA(isA<StateError>()),
        );

        cancellationCompleter.complete();
        await disposal;

        // Calling dispose again should be safe.
        await coordinator.dispose();

        await controller.close();
      },
    );

    test('serializes consecutive cancellation operations', () async {
      final firstCancellationCompleter = Completer<void>();

      var secondCancellationStarted = false;

      final firstController = StreamController<ChatStreamEvent>(
        onCancel: () => firstCancellationCompleter.future,
      );

      final secondController = StreamController<ChatStreamEvent>(
        onCancel: () {
          secondCancellationStarted = true;
        },
      );

      coordinator.subscribe(
        createStream: () => firstController.stream,
        onEvent: (_, _) {},
        onError: (_, _, _) {},
      );

      final firstCancellation = coordinator.cancel();

      // A new subscription can be created while the previous
      // subscription is still completing its cancellation.
      coordinator.subscribe(
        createStream: () => secondController.stream,
        onEvent: (_, _) {},
        onError: (_, _, _) {},
      );

      final secondCancellation = coordinator.cancel();

      await Future<void>.delayed(Duration.zero);

      expect(secondCancellationStarted, isFalse);

      firstCancellationCompleter.complete();

      await Future.wait([
        firstCancellation,
        secondCancellation,
      ]);

      expect(secondCancellationStarted, isTrue);

      await firstController.close();
      await secondController.close();
    });
  });
}
