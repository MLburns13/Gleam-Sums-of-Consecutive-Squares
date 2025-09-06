import argv
import gleam/erlang/process.{type Subject}
import gleam/float
import gleam/int
import gleam/io
import gleam/option
import gleam/otp/actor

pub fn main() {
  case argv.load().arguments {
    [n_str, k_str] ->
      case int.base_parse(n_str, 10) {
        Ok(n) ->
          case int.base_parse(k_str, 10) {
            Ok(k) -> start_with(n, k)
            Error(_) ->
              io.println("Error: second argument k is not a valid integer")
          }
        Error(_) -> io.println("Error: first argument N is not a valid integer")
      }
    _ -> io.println("Usage: lukas N k")
  }
}

pub fn start_with(n: Int, k: Int) {
  let num_workers = 16

  let assert Ok(boss) =
    actor.new(#(0, 0, option.None))
    |> actor.on_message(boss_handle)
    |> actor.start

  //Wait indefinitely to finish (could be changed to constant wait time)
  let _ =
    process.call_forever(boss.data, fn(reply: Subject(Int)) {
      StartJob(n, k, reply, boss.data, num_workers)
    })

  Nil
}

pub fn boss_handle(state, message: Message) -> actor.Next(_, Message) {
  case message {
    StartJob(max_start, length_k, caller, boss_subj, num_workers) -> {
      spawn_worker_pool(1, num_workers, max_start, length_k, boss_subj)
      actor.continue(#(num_workers, 0, option.Some(caller)))
    }

    WorkerDone(_) -> {
      let #(expected, received, caller_opt) = state
      let received2 = received + 1

      case received2 == expected {
        True -> {
          case caller_opt {
            option.Some(caller) -> actor.send(caller, 0)
            option.None -> Nil
          }
          actor.continue(#(0, 0, option.None))
        }
        False -> actor.continue(#(expected, received2, caller_opt))
      }
    }

    Get(reply) -> {
      actor.send(reply, 0)
      actor.continue(state)
    }

    Check(_, _, _) -> actor.continue(state)

    Work(_, _, _, _, _) -> actor.continue(state)
  }
}

pub fn spawn_worker_pool(
  i: Int,
  num_workers: Int,
  max_start: Int,
  k: Int,
  boss_subj: Subject(Message),
) {
  case i > num_workers {
    True -> Nil
    False -> {
      let assert Ok(w) =
        actor.new(0)
        |> actor.on_message(worker_handle)
        |> actor.start

      actor.send(w.data, Work(i, max_start, num_workers, k, boss_subj))

      spawn_worker_pool(i + 1, num_workers, max_start, k, boss_subj)
    }
  }
}

pub fn worker_handle(state: Int, message: Message) -> actor.Next(Int, Message) {
  case message {
    Work(start, max_start, step, k, boss_subj) -> {
      process_range(start, max_start, step, k)
      actor.send(boss_subj, WorkerDone(0))
      actor.continue(state)
    }
    _ -> actor.continue(state)
  }
}

pub fn process_range(s: Int, max_start: Int, step: Int, k: Int) {
  case s > max_start {
    True -> Nil
    False -> {
      let sum = sum_k_squares(s, k, 0.0)
      let found = check_is_perfect_square(sum)
      case found {
        True -> io.println(int.to_string(s))
        False -> Nil
      }
      process_range(s + step, max_start, step, k)
    }
  }
}

pub fn sum_k_squares(i: Int, k: Int, acc: Float) -> Float {
  case k == 0 {
    True -> acc
    False -> {
      let sq = int.to_float(i) *. int.to_float(i)
      sum_k_squares(i + 1, k - 1, acc +. sq)
    }
  }
}

pub fn check_is_perfect_square(x: Float) -> Bool {
  case float.square_root(x) {
    Ok(root) -> {
      let root_int = float.truncate(root)
      root == int.to_float(root_int)
    }
    Error(_) -> False
  }
}

pub type Message {
  StartJob(Int, Int, Subject(Int), Subject(Message), Int)
  WorkerDone(Int)
  Work(Int, Int, Int, Int, Subject(Message))
  Get(Subject(Int))
  Check(Int, Int, Subject(Message))
}
