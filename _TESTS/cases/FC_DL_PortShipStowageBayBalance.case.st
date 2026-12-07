PROGRAM TC_FC_DL_PortShipStowageBayBalance
VAR
    r : REAL;
    rCgOffM_o : REAL;
    bOver_o : BOOL;
END_VAR
r := FC_DL_PortShipStowageBayBalance(anWeightT := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], arDistM := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nBayCount := 1, rAllowTM := 1.0, rCgOffM => rCgOffM_o, bOver => bOver_o);
END_PROGRAM
