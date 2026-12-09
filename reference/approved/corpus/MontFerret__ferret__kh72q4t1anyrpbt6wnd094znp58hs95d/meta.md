We want to be able to add `ReplaceFunction(ctx context.Context, name string, source string) error` to `debugger.Session`. This will allow us to replace the source code for a query function while we are stopped. By passing `name` we will lookup the function similar to how a call written on the line we're stopped on would find it. Then we can pass a string to the `source` param that is a full declaration for that function with the same arity. Ex. `FUNC f(x) { RETURN x + 1 }` or `FUNC f(x) => x + 1`.

This source code should act as if it was declared where ever the original declaration is. It can hold anything a function body can hold. We can access variables, @params and functions that may not have been used in the original source code. As well as set values to VAR's. 

All calls made after using this method will use the new source. Current calls on stack will complete as they did before and we should stay stopped with the same frames and local vars.

We should be able to step into this code just like we would any other function. Line numbers will refer to the line number in the source param starting at 1.

This should only effect the session that you called this method on. All other sessions running the same plan and future runs will use the original source code.

Should return an error and not change anything if the session is not stopped on a line or the query function cannot be looked up or the source code is not a valid replacement declaration for the function that could run where the original declaration is.
