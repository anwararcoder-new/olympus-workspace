Currently `EvaluateFrame` for a debugging session does not allow expressions that invoke a function, so you cannot invoke a function during a debug session. I want to add a new method to `debugger.Session`: `Invoke(ctx context.Context, frame int, expression string) (debugger.Value, error)`.

It should be similar to `EvaluateFrame`, but you are able to invoke functions: both the functions that you declare in your query with FUNC and host functions (e.g. stdlib functions).

The function that you invoke should act as if the query itself invoked it at the point where that frame is paused. All the outside variables should be accessible from within the function with the value they currently hold. Any variable that is changed by the invoked function will remain changed, and the query will see those changes once it's resumed.

A breakpoint inside a function that you invoked with this method will not stop it. If the invoked function returns an error, Invoke will return that error. Any side effects that happened before that error will stay.

After Invoke returns you will be left at the same debug point as before, with the same frames.

If the session is not in a paused state, the frame you are trying to invoke the function on is not valid, or you are paused on an error, you will get an error returned. Same if the expression is calling a function that could not be called at that point in the query (e.g. you are calling a function that was defined inside another function from outside of that function). In these cases nothing runs and there are no side effects.
