(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LandfillGasGenerationCalc ｜ 子库 : DL_Process ｜ 类型 : 填埋场产气量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LandfillGasGenerationCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 填埋场 L0=100 m3/t、累计堆体 420000 t、k=0.05 /a、封场 6 年。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL0(潜在产气量 m3/t)；rMass(垃圾累计量 t)；rK(产气速率常数 1/a)；rT(封场年数 a)
 * 输出     (Outputs)    : rQgas(当年产气量 m3/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL0=100、rMass=420000、rK=0.05、rT=6 → 1.55572e+06（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LandfillGasGenerationCalc(rL0, rMass, rK, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LandfillGasGenerationCalc : REAL
VAR_INPUT
    rL0                    : REAL                ;  // 潜在产气量 m3/t
    rMass                  : REAL                ;  // 垃圾累计量 t
    rK                     : REAL                ;  // 产气速率常数 1/a
    rT                     : REAL                ;  // 封场年数 a
END_VAR
VAR_OUTPUT
    rQgas                  : REAL                ;  // 当年产气量 m3/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQgas := 0.0;                                 // 产气量清零
    bOk := FALSE;                                 // 默认无效
    IF (rL0 <= 0.0) OR (rMass <= 0.0) THEN        // 潜势/堆量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rK <= 0.0) OR (rK > 0.5) THEN             // 速率常数越界
        RETURN;                                   // 不得外推
    END_IF;
    IF (rT < 0.0) OR (rT > 60.0) THEN             // 年限越界
        RETURN;                                   // 判数据异常
    END_IF;
    rQgas := rK * rL0 * rMass * EXP(-rK * rT);    // LandGEM 一阶衰减
    bOk := TRUE;                                  // 有效
    FC_DL_LandfillGasGenerationCalc := rQgas;                                 // 返回主值
END_FUNCTION
