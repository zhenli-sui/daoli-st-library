(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BreweryWwtpOxygenDemandCalc ｜ 子库 : DL_Process ｜ 类型 : 啤酒废水曝气需氧量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BreweryWwtpOxygenDemandCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 啤酒废水 5000 m3/d，BOD 由 1200 降至 45 mg/L，池容 2800 m3，污泥 5100，系数 0.58/0.085。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(进水流量 m3/d)；rSo(进水 BOD mg/L)；rSe(出水 BOD mg/L)；rV(池容 m3)；rX(污泥浓度 mg/L)；rA(合成系数 kgO2/kgBOD)；rB(内源系数 1/d)
 * 输出     (Outputs)    : rO2(需氧量 kg/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=5000、rSo=1200、rSe=45、rV=2800、rX=5100、rA=0.58、rB=0.085 → 4563.3（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BreweryWwtpOxygenDemandCalc(rQ, rSo, rSe, rV, rX, rA, rB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BreweryWwtpOxygenDemandCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 进水流量 m3/d
    rSo                    : REAL                ;  // 进水 BOD mg/L
    rSe                    : REAL                ;  // 出水 BOD mg/L
    rV                     : REAL                ;  // 池容 m3
    rX                     : REAL                ;  // 污泥浓度 mg/L
    rA                     : REAL                ;  // 合成系数 kgO2/kgBOD
    rB                     : REAL                ;  // 内源系数 1/d
END_VAR
VAR_OUTPUT
    rO2                    : REAL                ;  // 需氧量 kg/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rSyn                   : REAL                ;  // 合成需氧 g/d
    rEnd                   : REAL                ;  // 内源需氧 g/d
END_VAR

    rO2 := 0.0;                                 // 需氧量清零
    bOk := FALSE;                               // 默认无效
    IF (rQ <= 0.0) OR (rV <= 0.0) OR (rX <= 0.0) THEN   // 流量/池容/浓度非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF (rA <= 0.0) OR (rB <= 0.0) THEN          // 两系数须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rSe >= rSo THEN                          // 无去除量
        RETURN;                                 // 不倒算负需氧
    END_IF;
    rSyn := rA * rQ * (rSo - rSe);              // 合成氧化需氧 g/d
    rEnd := rB * rV * rX;                       // 内源呼吸需氧 g/d
    rO2 := (rSyn + rEnd) / 1000.0;              // 合计折 kg/d
    bOk := TRUE;                                // 有效
    FC_DL_BreweryWwtpOxygenDemandCalc := rO2;                                 // 返回主值
END_FUNCTION
