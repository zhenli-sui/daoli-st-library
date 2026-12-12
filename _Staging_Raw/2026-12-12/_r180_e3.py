# -*- coding: utf-8 -*-
"""R180 班3 · E3 包：设备/工艺虚拟仿真 18 件（scenario-synth）"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_SimValveStictionModelCalc", "DL_Process", "调节阀粘滞仿真输出",
      ["粘滞模型：指令与阀位差小于死区时阀位保持，否则按 (1−粘滞率) 跟随。",
       "这是回路振荡的最常见人为根因，做闭环仿真必须先建这一段。"],
      [("rCmd_pct", "REAL", "控制器指令 %"), ("rPrev_pct", "REAL", "上周期阀位 %"),
       ("rDeadband_pct", "REAL", "粘滞死区 %"), ("rStick", "REAL", "粘滞率 0~1")],
      [("rPos_pct", "REAL", "本周期阀位 %"), ("bStuck", "BOOL", "是否卡住未动"),
       ("bOk", "BOOL", "数据有效")],
      """    rPos_pct := 0.0;                       // 默认出口
    bStuck := FALSE;
    bOk := FALSE;
    IF (rDeadband_pct < 0.0) OR (rDeadband_pct > 10.0) THEN
        RETURN;                            // 死区越界：非调节阀工况
    END_IF;
    IF (rStick < 0.0) OR (rStick >= 1.0) THEN
        RETURN;                            // 粘滞率越界
    END_IF;
    IF ABS(rCmd_pct - rPrev_pct) <= rDeadband_pct THEN
        rPos_pct := rPrev_pct;             // 死区内保持
        bStuck := TRUE;
    ELSE
        rPos_pct := rPrev_pct + (rCmd_pct - rPrev_pct) * (1.0 - rStick);   // 跟随
    END_IF;
    bOk := TRUE;""",
      py="rPrev_pct+(rCmd_pct-rPrev_pct)*(1.0-rStick) if abs(rCmd_pct-rPrev_pct)>rDeadband_pct else rPrev_pct",
      vec=dict(rCmd_pct=52.0, rPrev_pct=40.0, rDeadband_pct=2.0, rStick=0.3),
      tags=["仿真", "阀门", "粘滞"], sid="VS-SIM-STICK-01",
      boundary=["死区越 [0,10]%、粘滞率越 [0,1) 返回 0 且 ok=FALSE",
                "粘滞率 0 表示理想阀；实际气动薄膜阀粘滞率 0.1~0.4，须按实测阶跃辨识"],
      example="rPos := FC_DL_SimValveStictionModelCalc(52.0, 40.0, 2.0, 0.3, rOut, bStuck, bOk);"),

    Q("FC_DL_SimThermoWellLagCalc", "DL_Process", "热电偶套管一阶滞后系数",
      ["一阶滤波系数 α = 1 − exp(−Δt/τ)；τ 为套管时间常数，仿真离散化必用。",
       "τ 被低估会让仿真里的控制回路显得比现场快一倍，整定全错。"],
      [("rDt_s", "REAL", "仿真步长 s"), ("rTau_s", "REAL", "套管时间常数 s")],
      [("rAlpha", "REAL", "滤波系数 0~1"), ("bOk", "BOOL", "数据有效")],
      """    rAlpha := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 步长越界：仿真时钟错
    END_IF;
    IF (rTau_s <= 0.0) OR (rTau_s > 600.0) THEN
        RETURN;                            // 时间常数越界：套管规格缺失
    END_IF;
    rAlpha := 1.0 - EXP(-rDt_s / rTau_s);   // 一阶离散系数
    bOk := TRUE;""",
      py="1.0-math.exp(-rDt_s/rTau_s)",
      vec=dict(rDt_s=1.0, rTau_s=20.0),
      tags=["仿真", "热电偶", "套管滞后"], sid="VS-SIM-TW-01",
      boundary=["步长越 (0,60] s、时间常数越 (0,600] s 返回 0 且 ok=FALSE",
                "α 只对一阶对象严格成立；套管带保护管时为二阶，须串两级一阶近似"],
      example="rA := FC_DL_SimThermoWellLagCalc(1.0, 20.0, rOut, bOk);"),

    Q("FC_DL_SimAccumPrechargeCalc", "DL_Process", "蓄能器有效排油量仿真",
      ["等温/绝热折中：ΔV = V0·[(P1/P)^(1/n) − (P1/P2)^(1/n)]，n 取 1.4（绝热）。",
       "预充压力选低会挤不出油，选高则储能量不足，仿真先定 V0 与 P1。"],
      [("rV0_L", "REAL", "蓄能器总容积 L"), ("rP1_bar", "REAL", "预充压力 bar"),
       ("rP_bar", "REAL", "最低工作压力 bar"), ("rP2_bar", "REAL", "最高工作压力 bar")],
      [("rDv_L", "REAL", "有效排油量 L"), ("bOk", "BOOL", "数据有效")],
      """    rDv_L := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rV0_L <= 0.0 THEN
        RETURN;                            // 容积非正：选型表缺失
    END_IF;
    IF (rP1_bar <= 0.0) OR (rP_bar <= rP1_bar) OR (rP2_bar <= rP_bar) THEN
        RETURN;                            // 压力关系错：须 P1 < P < P2
    END_IF;
    rDv_L := rV0_L * (EXPT(rP1_bar / rP_bar, 1.0 / 1.4) - EXPT(rP1_bar / rP2_bar, 1.0 / 1.4));   // 有效排油
    IF rDv_L <= 0.0 THEN
        rDv_L := 0.0;                      // 非正：参数组合无意义
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rV0_L*((rP1_bar/rP_bar)**(1.0/1.4)-(rP1_bar/rP2_bar)**(1.0/1.4))",
      vec=dict(rV0_L=10.0, rP1_bar=63.0, rP_bar=100.0, rP2_bar=160.0),
      tags=["仿真", "蓄能器", "预充"], sid="VS-SIM-ACC-01",
      boundary=["容积非正、压力关系非 P1<P<P2 返回 0 且 ok=FALSE",
                "指数 1.4 为绝热；慢速排油应按等温 1.0，两者结果差 10~15%"],
      example="rV := FC_DL_SimAccumPrechargeCalc(10.0, 63.0, 100.0, 160.0, rOut, bOk);"),

    Q("FC_DL_SimConveyorBottleneckCalc", "DL_Process", "输送线瓶颈通过能力",
      ["瓶颈能力 = 3600 / 瓶颈节拍 × 可用率，件/h；可用率含故障与换型损失。",
       "产线仿真先找瓶颈，再谈平衡，否则改善投在非瓶颈上等于零收益。"],
      [("rCycle_s", "REAL", "瓶颈工位节拍 s/件"), ("rAvail", "REAL", "可用率 0~1")],
      [("rCapacity_ph", "REAL", "通过能力 件/h"), ("bOk", "BOOL", "数据有效")],
      """    rCapacity_ph := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rCycle_s <= 0.0) OR (rCycle_s > 3600.0) THEN
        RETURN;                            // 节拍越界：测时数据缺失
    END_IF;
    IF (rAvail <= 0.1) OR (rAvail > 1.0) THEN
        RETURN;                            // 可用率越界
    END_IF;
    rCapacity_ph := 3600.0 / rCycle_s * rAvail;   // 通过能力
    bOk := TRUE;""",
      py="3600.0/rCycle_s*rAvail",
      vec=dict(rCycle_s=45.0, rAvail=0.88),
      tags=["仿真", "输送线", "瓶颈"], sid="VS-SIM-CONV-01",
      boundary=["节拍越 (0,3600] s、可用率越 (0.1,1] 返回 0 且 ok=FALSE",
                "可用率须用同一统计窗口（班次/周）的实测值；混用会把能力算虚高"],
      example="rC := FC_DL_SimConveyorBottleneckCalc(45.0, 0.88, rOut, bOk);"),

    Q("FC_DL_SimBatchReactorHeatBalanceCalc", "DL_Process", "间歇釜换热面积需求",
      ["A = Q / (K·ΔTlm)，ΔTlm 取对数平均温差；夹套 vs 内盘管 K 差 3~5 倍。",
       "间歇反应放大失败，一半原因在此式里 K 取值过于乐观。"],
      [("rQ_kW", "REAL", "需移除/加入热负荷 kW"), ("rK_Wm2K", "REAL", "总传热系数 W/(m²·K)"),
       ("rDt1_K", "REAL", "热端温差 K"), ("rDt2_K", "REAL", "冷端温差 K")],
      [("rArea_m2", "REAL", "所需换热面积 m²"), ("rDtlm_K", "REAL", "对数平均温差 K"),
       ("bOk", "BOOL", "数据有效")],
      """    rArea_m2 := 0.0;                       // 默认出口
    rDtlm_K := 0.0;
    bOk := FALSE;
    IF (rK_Wm2K < 50.0) OR (rK_Wm2K > 3000.0) THEN
        RETURN;                            // K 越界：传热面型式未定
    END_IF;
    IF (rDt1_K <= 0.0) OR (rDt2_K <= 0.0) THEN
        RETURN;                            // 温差非正：无传热推动力
    END_IF;
    IF ABS(rDt1_K - rDt2_K) < 0.5 THEN
        rDtlm_K := rDt1_K;                 // 温差接近：退化为算术平均
    ELSE
        rDtlm_K := (rDt1_K - rDt2_K) / LN(rDt1_K / rDt2_K);   // 对数平均
    END_IF;
    rArea_m2 := ABS(rQ_kW) * 1000.0 / (rK_Wm2K * rDtlm_K);   // 面积
    bOk := TRUE;""",
      py="abs(rQ_kW)*1000.0/(rK_Wm2K*((rDt1_K-rDt2_K)/math.log(rDt1_K/rDt2_K)))",
      vec=dict(rQ_kW=120.0, rK_Wm2K=350.0, rDt1_K=60.0, rDt2_K=25.0),
      tags=["仿真", "反应釜", "热平衡"], sid="VS-SIM-RX-01",
      boundary=["K 越 [50,3000]、温差非正返回 0 且 ok=FALSE；两端温差 <0.5 K 退化为算术平均",
                "K 为洁净工况；结垢后叠加污垢热阻，放大设计须再留 20% 余量"],
      example="rA := FC_DL_SimBatchReactorHeatBalanceCalc(120.0, 350.0, 60.0, 25.0, rOut, rDtlm, bOk);"),

    Q("FC_DL_SimMotorThermalRiseCalc", "DL_Process", "电机稳态温升仿真",
      ["稳态温升 ΔT = P损/(A·h)；短时按 ΔT(t) = ΔT∞·(1 − e^(−t/τ)) 过渡。",
       "仿真里电机温升是限流保护的边界条件，跳过它做加速曲线必然报过热。"],
      [("rLoss_W", "REAL", "总损耗 W"), ("rArea_m2", "REAL", "散热面积 m²"),
       ("rH_Wm2K", "REAL", "散热系数 W/(m²·K)")],
      [("rDtInf_K", "REAL", "稳态温升 K"), ("bOk", "BOOL", "数据有效")],
      """    rDtInf_K := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rLoss_W < 0.0 THEN
        RETURN;                            // 负损耗：非电动工况
    END_IF;
    IF (rArea_m2 <= 0.0) OR (rH_Wm2K <= 0.0) THEN
        RETURN;                            // 面积或散热系数非正：机型参数缺失
    END_IF;
    rDtInf_K := rLoss_W / (rArea_m2 * rH_Wm2K);   // 稳态温升
    IF rDtInf_K > 200.0 THEN
        rDtInf_K := 0.0;                   // 超 200 K：已远超绝缘极限，参数错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rLoss_W/(rArea_m2*rH_Wm2K)",
      vec=dict(rLoss_W=1200.0, rArea_m2=1.5, rH_Wm2K=12.0),
      tags=["仿真", "电机", "温升"], sid="VS-SIM-MOT-01",
      boundary=["负损耗、面积或散热系数非正返回 0 且 ok=FALSE；温升超 200 K 判参数错",
                "散热系数按自然对流 10~14；强迫风冷 25~40，取错会把温升算高 2~3 倍"],
      example="rD := FC_DL_SimMotorThermalRiseCalc(1200.0, 1.5, 12.0, rOut, bOk);"),

    Q("FC_DL_SimCableThermalTimeConstCalc", "DL_Process", "电缆热时间常数仿真",
      ["τ = R_th·C_th；R_th 为热阻 K/W，C_th 为单位长度热容 J/(m·K) 乘长度。",
       "短时过载能力全由 τ 决定，仿真里 τ 错会让应急时间差一倍。"],
      [("rRth_KW", "REAL", "热阻 K/W"), ("rCth_JK", "REAL", "热容 J/K")],
      [("rTau_min", "REAL", "热时间常数 min"), ("bOk", "BOOL", "数据有效")],
      """    rTau_min := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rRth_KW <= 0.0) OR (rRth_KW > 100.0) THEN
        RETURN;                            // 热阻越界：敷设方式未定
    END_IF;
    IF (rCth_JK <= 0.0) OR (rCth_JK > 1.0E7) THEN
        RETURN;                            // 热容越界
    END_IF;
    rTau_min := rRth_KW * rCth_JK / 60.0;  // 时间常数
    IF rTau_min > 600.0 THEN
        rTau_min := 0.0;                   // 超 10 h：远超电缆常规范围
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rRth_KW*rCth_JK/60.0",
      vec=dict(rRth_KW=1.8, rCth_JK=2400.0),
      tags=["仿真", "电缆", "热时间常数"], sid="VS-SIM-CABLE-01",
      boundary=["热阻越 (0,100] K/W、热容越 (0,1e7] J/K 返回 0 且 ok=FALSE",
                "热容须用整根电缆总值；只用单位长度值会使 τ 小两个数量级"],
      example="rTau := FC_DL_SimCableThermalTimeConstCalc(1.8, 2400.0, rOut, bOk);"),

    Q("FC_DL_SimPumpStartTorqueCalc", "DL_Process", "泵启动加速时间仿真",
      ["加速时间 t = J·Δω / (T_avg − T_load)，s；J 含电机与泵转子惯量。",
       "启动时间超 10 s 通常是惯量或电压跌落问题，仿真先算它再定启动方式。"],
      [("rJ_kgm2", "REAL", "总转动惯量 kg·m²"), ("rDn_rpm", "REAL", "转速差 rpm"),
       ("rTavg_Nm", "REAL", "平均加速转矩 N·m"), ("rTload_Nm", "REAL", "平均负载转矩 N·m")],
      [("rT_s", "REAL", "加速时间 s"), ("bOk", "BOOL", "数据有效")],
      """    rT_s := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rJ_kgm2 <= 0.0) OR (rJ_kgm2 > 1000.0) THEN
        RETURN;                            // 惯量越界：机组参数缺失
    END_IF;
    IF (rTavg_Nm - rTload_Nm) <= 0.0 THEN
        RETURN;                            // 净加速转矩非正：启动失败
    END_IF;
    rT_s := rJ_kgm2 * (rDn_rpm * 6.283185307179586 / 60.0) / (rTavg_Nm - rTload_Nm);   // 加速时间
    bOk := TRUE;""",
      py="rJ_kgm2*(rDn_rpm*2.0*math.pi/60.0)/(rTavg_Nm-rTload_Nm)",
      vec=dict(rJ_kgm2=2.5, rDn_rpm=1480.0, rTavg_Nm=180.0, rTload_Nm=60.0),
      tags=["仿真", "泵", "启动转矩"], sid="VS-SIM-PUMP-01",
      boundary=["惯量越 (0,1000] kg·m²、净加速转矩非正返回 0 且 ok=FALSE",
                "平均转矩取启动过程积分均值；用额定转矩代替会低估时间 2~4 倍（堵转段转矩低）"],
      example="rT := FC_DL_SimPumpStartTorqueCalc(2.5, 1480.0, 180.0, 60.0, rOut, bOk);"),

    Q("FC_DL_SimFanAffinityLawCalc", "DL_Process", "风机相似定律变频功耗",
      ["P2 = P1·(n2/n1)³；风量按一次方、压头按二次方同比例变化。",
       "变频节能账全靠这条三次方关系，仿真里用线性折算会把收益算小一半。"],
      [("rP1_kW", "REAL", "原工况功率 kW"), ("rN1_rpm", "REAL", "原转速 rpm"),
       ("rN2_rpm", "REAL", "新转速 rpm")],
      [("rP2_kW", "REAL", "新工况功率 kW"), ("bOk", "BOOL", "数据有效")],
      """    rP2_kW := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rN1_rpm <= 0.0) OR (rN2_rpm <= 0.0) THEN
        RETURN;                            // 转速非正：变频器未运行
    END_IF;
    IF (rN2_rpm / rN1_rpm < 0.2) OR (rN2_rpm / rN1_rpm > 1.2) THEN
        RETURN;                            // 转速比越界：超出相似定律适用范围
    END_IF;
    rP2_kW := rP1_kW * EXPT(rN2_rpm / rN1_rpm, 3.0);   // 相似定律
    bOk := TRUE;""",
      py="rP1_kW*(rN2_rpm/rN1_rpm)**3.0",
      vec=dict(rP1_kW=75.0, rN1_rpm=1450.0, rN2_rpm=1160.0),
      tags=["仿真", "风机", "相似定律"], sid="VS-SIM-FAN-01",
      boundary=["转速非正、转速比越 [0.2,1.2] 返回 0 且 ok=FALSE",
                "相似定律不含管网静压份额；静压占比高时实际节能小于三次方预期"],
      example="rP := FC_DL_SimFanAffinityLawCalc(75.0, 1450.0, 1160.0, rOut, bOk);"),

    Q("FC_DL_SimHxrFoulingCalc", "DL_Process", "换热器结垢后总传热系数",
      ["1/K_f = 1/K_c + R_f；R_f 为污垢热阻 (m²·K)/W。",
       "仿真中忽略 R_f 会让换热面积设计偏小 15~30%，投运即不达标。"],
      [("rKc_Wm2K", "REAL", "洁净总传热系数 W/(m²·K)"), ("rRf_m2KW", "REAL", "污垢热阻 (m²·K)/W")],
      [("rKf_Wm2K", "REAL", "结垢后总传热系数 W/(m²·K)"), ("bOk", "BOOL", "数据有效")],
      """    rKf_Wm2K := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rKc_Wm2K < 50.0) OR (rKc_Wm2K > 5000.0) THEN
        RETURN;                            // 洁净 K 越界：介质或型式未定
    END_IF;
    IF (rRf_m2KW < 0.0) OR (rRf_m2KW > 0.005) THEN
        RETURN;                            // 污垢热阻越界：超出工程常见上限
    END_IF;
    rKf_Wm2K := 1.0 / (1.0 / rKc_Wm2K + rRf_m2KW);   // 结垢后 K
    bOk := TRUE;""",
      py="1.0/(1.0/rKc_Wm2K+rRf_m2KW)",
      vec=dict(rKc_Wm2K=800.0, rRf_m2KW=0.00035),
      tags=["仿真", "换热器", "结垢"], sid="VS-SIM-HXR-01",
      boundary=["洁净 K 越 [50,5000]、污垢热阻越 [0,0.005] 返回 0 且 ok=FALSE",
                "污垢热阻按 TEMA 推荐值取值；循环水 0.00017~0.00035，污水侧可到 0.0009"],
      example="rK := FC_DL_SimHxrFoulingCalc(800.0, 0.00035, rOut, bOk);"),

    Q("FC_DL_SimAirLeakFlowCalc", "DL_Process", "压缩空气泄漏量估算",
      ["泄漏量 = V·(p1 − p2)/(t·p_atm)，Nm³/min；停机保压法实测。",
       "工厂压缩空气 20~30% 是泄漏，仿真能耗基线必须先扣掉这块。"],
      [("rV_m3", "REAL", "系统容积 m³"), ("rP1_bar", "REAL", "起始表压 bar"),
       ("rP2_bar", "REAL", "终止表压 bar"), ("rT_min", "REAL", "降压耗时 min")],
      [("rLeak_Nm3min", "REAL", "泄漏量 Nm³/min"), ("bOk", "BOOL", "数据有效")],
      """    rLeak_Nm3min := 0.0;                   // 默认出口
    bOk := FALSE;
    IF rV_m3 <= 0.0 THEN
        RETURN;                            // 容积非正：管网图缺失
    END_IF;
    IF rT_min <= 0.0 THEN
        RETURN;                            // 耗时为零：无法计算
    END_IF;
    IF rP1_bar <= rP2_bar THEN
        RETURN;                            // 压降非正：未发生泄漏
    END_IF;
    rLeak_Nm3min := rV_m3 * (rP1_bar - rP2_bar) / (rT_min * 1.013);   // 泄漏量
    bOk := TRUE;""",
      py="rV_m3*(rP1_bar-rP2_bar)/(rT_min*1.013)",
      vec=dict(rV_m3=12.0, rP1_bar=7.0, rP2_bar=5.5, rT_min=10.0),
      tags=["仿真", "压缩空气", "泄漏"], sid="VS-SIM-AIR-01",
      boundary=["容积或耗时为非正、压降非正返回 0 且 ok=FALSE",
                "停机保压法必须无生产用气；带生产测会把用气量算成泄漏，虚高数倍"],
      example="rQ := FC_DL_SimAirLeakFlowCalc(12.0, 7.0, 5.5, 10.0, rOut, bOk);"),

    Q("FC_DL_SimSteamTrapLossCalc", "DL_Process", "疏水阀泄漏蒸汽损失",
      ["损失 = 泄漏凝水量 × 闪蒸率；闪蒸率 = (h_f1 − h_f2)/h_fg2。",
       "疏水阀失效是蒸汽系统最大隐性损失，仿真里按 5~10% 泄漏建基线。"],
      [("rCond_kgh", "REAL", "疏水量 kg/h"), ("rHf1_kJkg", "REAL", "上游饱和水焓 kJ/kg"),
       ("rHf2_kJkg", "REAL", "下游饱和水焓 kJ/kg"), ("rHfg2_kJkg", "REAL", "下游汽化潜热 kJ/kg")],
      [("rLoss_kgh", "REAL", "闪蒸蒸汽损失 kg/h"), ("bOk", "BOOL", "数据有效")],
      """    rLoss_kgh := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rCond_kgh < 0.0 THEN
        RETURN;                            // 负疏水量：计量反号
    END_IF;
    IF rHfg2_kJkg <= 0.0 THEN
        RETURN;                            // 潜热非正：蒸汽表查错
    END_IF;
    IF rHf1_kJkg <= rHf2_kJkg THEN
        RETURN;                            // 上游焓不高于下游：无闪蒸
    END_IF;
    rLoss_kgh := rCond_kgh * (rHf1_kJkg - rHf2_kJkg) / rHfg2_kJkg;   // 闪蒸损失
    bOk := TRUE;""",
      py="rCond_kgh*(rHf1_kJkg-rHf2_kJkg)/rHfg2_kJkg",
      vec=dict(rCond_kgh=500.0, rHf1_kJkg=762.0, rHf2_kJkg=504.0, rHfg2_kJkg=2202.0),
      tags=["仿真", "疏水阀", "损失"], sid="VS-SIM-TRAP-01",
      boundary=["疏水量为负、潜热非正、上游焓不高于下游返回 0 且 ok=FALSE",
                "只算闪蒸；阀芯直漏的活蒸汽损失不计入此式，须用超声测漏单列"],
      example="rL := FC_DL_SimSteamTrapLossCalc(500.0, 762.0, 504.0, 2202.0, rOut, bOk);"),

    Q("FC_DL_SimTransformerLossCalc", "DL_Process", "变压器负载损耗仿真",
      ["总损耗 = P0 + Pk·(S/Sr)²；P0 空载铁损、Pk 额定负载铜损。",
       "轻载时铁损占主导，用「损耗∝负载」的线性假设会把基线算错 30%。"],
      [("rP0_kW", "REAL", "空载损耗 kW"), ("rPk_kW", "REAL", "额定负载损耗 kW"),
       ("rS_kVA", "REAL", "实际负载 kVA"), ("rSr_kVA", "REAL", "额定容量 kVA")],
      [("rLoss_kW", "REAL", "总损耗 kW"), ("rLoad_pct", "REAL", "负载率 %"),
       ("bOk", "BOOL", "数据有效")],
      """    rLoss_kW := 0.0;                       // 默认出口
    rLoad_pct := 0.0;
    bOk := FALSE;
    IF (rSr_kVA <= 0.0) OR (rP0_kW < 0.0) OR (rPk_kW < 0.0) THEN
        RETURN;                            // 铭牌数据缺失或反号
    END_IF;
    IF rS_kVA < 0.0 THEN
        RETURN;                            // 负负载：计量反号
    END_IF;
    rLoad_pct := 100.0 * rS_kVA / rSr_kVA; // 负载率
    rLoss_kW := rP0_kW + rPk_kW * EXPT(rS_kVA / rSr_kVA, 2.0);   // 总损耗
    bOk := TRUE;""",
      py="rP0_kW+rPk_kW*(rS_kVA/rSr_kVA)**2.0",
      vec=dict(rP0_kW=1.2, rPk_kW=9.5, rS_kVA=800.0, rSr_kVA=1000.0),
      tags=["仿真", "变压器", "损耗"], sid="VS-SIM-TR-01",
      boundary=["额定容量非正、损耗为负、负载为负返回 0 且 ok=FALSE",
                "铜损按负载率平方；谐波负载须再乘谐波附加损耗系数 1.05~1.15"],
      example="rL := FC_DL_SimTransformerLossCalc(1.2, 9.5, 800.0, 1000.0, rOut, rLoad, bOk);"),

    Q("FC_DL_SimClosedLoopStepCalc", "DL_Process", "二阶闭环阶跃超调仿真",
      ["超调 Mp = exp(−πζ/√(1−ζ²))，ζ 为阻尼比；仿真用它校核整定是否过激。",
       "ζ<0.4 时超调超 25%，多数温度回路不允许；这是整定验收的第一条。"],
      [("rZeta", "REAL", "阻尼比 0~1")],
      [("rMp_pct", "REAL", "超调量 %"), ("bOk", "BOOL", "数据有效")],
      """    rMp_pct := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rZeta <= 0.05) OR (rZeta >= 1.0) THEN
        RETURN;                            // 阻尼比越界：过阻尼无超调或无阻尼振荡
    END_IF;
    rMp_pct := 100.0 * EXP(-3.14159265358979 * rZeta / SQRT(1.0 - rZeta * rZeta));   // 超调
    bOk := TRUE;""",
      py="100.0*math.exp(-math.pi*rZeta/math.sqrt(1.0-rZeta*rZeta))",
      vec=dict(rZeta=0.5),
      tags=["仿真", "pid", "阶跃"], sid="VS-SIM-STEP-01",
      boundary=["阻尼比越 (0.05,1) 返回 0 且 ok=FALSE",
                "仅对标准二阶无零点的对象成立；带微分作用或零点时会额外增大超调"],
      example="rM := FC_DL_SimClosedLoopStepCalc(0.5, rOut, bOk);"),

    Q("FC_DL_SimEncoderQuantErrorCalc", "DL_Process", "编码器量化误差仿真",
      ["量化误差峰值 = 行程 / (2^位数 × 2)，即半个分辨率；用于仿真测速噪声底。",
       "低速时量化误差主导速度波动，仿真不加它会把低速平稳性算得过于乐观。"],
      [("rRange_mm", "REAL", "全行程 mm"), ("rBits", "REAL", "编码器位数")],
      [("rErr_mm", "REAL", "量化误差峰值 mm"), ("rRes_mm", "REAL", "单脉冲分辨率 mm"),
       ("bOk", "BOOL", "数据有效")],
      """    rErr_mm := 0.0;                        // 默认出口
    rRes_mm := 0.0;
    bOk := FALSE;
    IF (rRange_mm <= 0.0) OR (rRange_mm > 100000.0) THEN
        RETURN;                            // 行程越界：机械参数缺失
    END_IF;
    IF (rBits < 8.0) OR (rBits > 24.0) THEN
        RETURN;                            // 位数越界：非通用编码器
    END_IF;
    rRes_mm := rRange_mm / EXPT(2.0, rBits);   // 分辨率
    rErr_mm := rRes_mm / 2.0;              // 半个分辨率
    bOk := TRUE;""",
      py="rRange_mm/2.0**rBits/2.0",
      vec=dict(rRange_mm=1000.0, rBits=20.0),
      tags=["仿真", "编码器", "量化误差"], sid="VS-SIM-ENC-01",
      boundary=["行程越 (0,100000] mm、位数越 [8,24] 返回 0 且 ok=FALSE",
                "位数指单圈位数还是多圈总位数须分清；串行绝对编码器还含传输延迟误差"],
      example="rE := FC_DL_SimEncoderQuantErrorCalc(1000.0, 20.0, rOut, rRes, bOk);"),

    Q("FC_DL_SimAnalogNoiseChainCalc", "DL_Process", "模拟链路噪声合成",
      ["总噪声 = √(Σ各环节噪声²)，不相关噪声按功率相加；用于估算有效分辨率。",
       "仿真里把噪声按代数和相加会高估 2~3 倍，导致滤波参数整得过慢。"],
      [("rN1_uV", "REAL", "环节 1 噪声 μV"), ("rN2_uV", "REAL", "环节 2 噪声 μV"),
       ("rN3_uV", "REAL", "环节 3 噪声 μV")],
      [("rNtot_uV", "REAL", "合成噪声 μV"), ("bOk", "BOOL", "数据有效")],
      """    rNtot_uV := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rN1_uV < 0.0) OR (rN2_uV < 0.0) OR (rN3_uV < 0.0) THEN
        RETURN;                            // 负噪声：数据录入错
    END_IF;
    IF (rN1_uV + rN2_uV + rN3_uV) <= 0.0 THEN
        RETURN;                            // 全零：无噪声源
    END_IF;
    rNtot_uV := SQRT(rN1_uV * rN1_uV + rN2_uV * rN2_uV + rN3_uV * rN3_uV);   // 功率相加
    bOk := TRUE;""",
      py="math.sqrt(rN1_uV**2+rN2_uV**2+rN3_uV**2)",
      vec=dict(rN1_uV=3.0, rN2_uV=4.0, rN3_uV=12.0),
      tags=["仿真", "模拟链路", "噪声"], sid="VS-SIM-NOISE-01",
      boundary=["任一噪声为负或全零返回 0 且 ok=FALSE",
                "仅对不相关白噪声成立；含 50 Hz 工频等相关干扰须按矢量和另算"],
      example="rN := FC_DL_SimAnalogNoiseChainCalc(3.0, 4.0, 12.0, rOut, bOk);"),

    Q("FC_DL_SimSmithPredictCalc", "DL_Process", "史密斯预估器增益仿真",
      ["预估器模型增益 Kp 与对象增益 K 的比值即失配度；比值偏离 1 则补偿退化。",
       "纯滞后对象用普通 PID 必振荡，仿真先验证预估器失配容忍度。"],
      [("rKobj", "REAL", "对象增益"), ("rKmodel", "REAL", "模型增益"),
       ("rTheta_s", "REAL", "纯滞后 s"), ("rTau_s", "REAL", "时间常数 s")],
      [("rMismatch", "REAL", "增益失配度"), ("rThetaRatio", "REAL", "滞后/时间常数比"),
       ("bOk", "BOOL", "数据有效")],
      """    rMismatch := 0.0;                      // 默认出口
    rThetaRatio := 0.0;
    bOk := FALSE;
    IF rKmodel <= 0.0 THEN
        RETURN;                            // 模型增益非正：辨识失败
    END_IF;
    IF rTau_s <= 0.0 THEN
        RETURN;                            // 时间常数非正
    END_IF;
    IF rTheta_s < 0.0 THEN
        RETURN;                            // 负滞后：模型结构错
    END_IF;
    rMismatch := rKobj / rKmodel;          // 增益失配度
    rThetaRatio := rTheta_s / rTau_s;      // 滞后与惯性之比
    bOk := TRUE;""",
      py="rKobj/rKmodel",
      vec=dict(rKobj=1.8, rKmodel=2.0, rTheta_s=30.0, rTau_s=120.0),
      tags=["仿真", "smith", "预估"], sid="VS-SIM-SMITH-01",
      boundary=["模型增益或时间常数非正、滞后为负返回 0 且 ok=FALSE",
                "失配度在 0.8~1.2 内预估器仍有效；超过 1.5 应改用内模或 MPC，而非硬调 PID"],
      example="rM := FC_DL_SimSmithPredictCalc(1.8, 2.0, 30.0, 120.0, rOut, rRatio, bOk);"),

    Q("FC_DL_SimQueueUtilizationCalc", "DL_Process", "排队系统利用率与等待",
      ["利用率 ρ = λ/(c·μ)；M/M/1 平均等待 W = ρ/(μ − λ)，min。",
       "ρ 超 0.85 后等待时间非线性爆炸，这是产线缓冲设计的硬约束。"],
      [("rLambda", "REAL", "到达率 件/min"), ("rMu", "REAL", "单台服务率 件/min"),
       ("rC", "REAL", "并行服务台数")],
      [("rRho", "REAL", "利用率 0~1"), ("rWait_min", "REAL", "平均等待 min"),
       ("bOk", "BOOL", "数据有效")],
      """    rRho := 0.0;                           // 默认出口
    rWait_min := 0.0;
    bOk := FALSE;
    IF (rMu <= 0.0) OR (rC < 1.0) THEN
        RETURN;                            // 服务率或台数非正：产能模型缺失
    END_IF;
    IF rLambda < 0.0 THEN
        RETURN;                            // 负到达率
    END_IF;
    rRho := rLambda / (rC * rMu);          // 利用率
    IF rRho >= 1.0 THEN
        rRho := 0.0;                       // 到达超过能力：队列无界
        RETURN;
    END_IF;
    rWait_min := rRho / (rC * rMu - rLambda);   // 平均等待
    bOk := TRUE;""",
      py="rLambda/(rC*rMu)/(rC*rMu-rLambda)",
      vec=dict(rLambda=4.0, rMu=1.2, rC=4.0),
      tags=["仿真", "排队", "利用率"], sid="VS-SIM-QUEUE-01",
      boundary=["服务率非正、台数小于 1、到达率为负返回 0 且 ok=FALSE；利用率 ≥1 判队列无界",
                "等待按 M/M/c 近似；确定性节拍产线应改用 D/D/1 模型，M/M/c 会高估等待"],
      example="rW := FC_DL_SimQueueUtilizationCalc(4.0, 1.2, 4.0, rOut, rRho, bOk);"),
]
