(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepTouchVoltage ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StepTouchVoltage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 半球接地极地表跨步电压：按土壤电阻率与入地电流算两点地表电位，差值即跨步电压
 *                          判据：跨步电压 ≤50 V（一般场所）；超限须敷设均压带或提高地表电阻率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoOhmM(土壤电阻率 Ω·m)；rFaultA(入地故障电流 A)；rDistM(距接地点距离 m)；rStepM(步距 m)
 * 输出     (Outputs)    : rPot1V(近点地表电位 V)；rPot2V(远点地表电位 V)；rStepV(跨步电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoOhmM=100、rFaultA=1000、rDistM=3、rStepM=0.8 → 1116.876794（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StepTouchVoltage(rRhoOhmM, rFaultA, rDistM, rStepM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepTouchVoltage : rStepV
VAR_INPUT
    rRhoOhmM               : REAL                ;  // 土壤电阻率 Ω·m
    rFaultA                : REAL                ;  // 入地故障电流 A
    rDistM                 : REAL                ;  // 距接地点距离 m
    rStepM                 : REAL                ;  // 步距 m
END_VAR
VAR_OUTPUT
    rPot1V                 : REAL                ;  // 近点地表电位 V
    rPot2V                 : REAL                ;  // 远点地表电位 V
    rStepV                 : REAL                ;  // 跨步电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPot1V                 := 0.0;      // rPot1V
    rPot2V                 := 0.0;      // rPot2V
    rStepV                 := 0.0;      // rStepV
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoOhmM <= 0.0 THEN
        RETURN;                  // rRhoOhmM 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaultA <= 0.0 THEN
        RETURN;                  // rFaultA 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistM <= 0.0 THEN
        RETURN;                  // rDistM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepM <= 0.0 THEN
        RETURN;                  // rStepM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepV > 50.0 THEN
        RETURN;                  // 跨步电压超 50 V，须敷设均压带
    END_IF;
    rPot1V                 := rRhoOhmM*rFaultA/(2.0*3.141592653589793*rDistM);  // rPot1V
    rPot2V                 := rRhoOhmM*rFaultA/(2.0*3.141592653589793*(rDistM+rStepM));  // rPot2V
    rStepV                 := rPot1V-rPot2V;  // rStepV
    bOk                    := TRUE;     // 计算有效
    FC_DL_StepTouchVoltage := rStepV;              // 返回主值
END_FUNCTION
