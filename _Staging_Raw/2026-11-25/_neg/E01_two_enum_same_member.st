TYPE E_TEST_Alpha :
(
    IDLE  := 0,
    FAULT := 90
);
END_TYPE

TYPE E_TEST_Beta :
(
    IDLE  := 0,
    FAULT := 90
);
END_TYPE

FUNCTION_BLOCK FB_TEST_EnumScope
VAR_INPUT
    eA : E_TEST_Alpha;
    eB : E_TEST_Beta;
END_VAR
VAR_OUTPUT
    xOut : BOOL;
END_VAR
xOut := (eA = E_TEST_Alpha#IDLE) AND (eB = E_TEST_Beta#FAULT);
END_FUNCTION_BLOCK
