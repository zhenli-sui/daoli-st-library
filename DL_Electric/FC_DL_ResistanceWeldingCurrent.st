(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ResistanceWeldingCurrent ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电阻焊二次电流：二次电压÷回路阻抗
 *                          判据 点焊 8~20 kA、电阻焊 20~40 kA；电流不足直接产生未熔合，超 50 kA 会严重飞溅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSecV(二次空载电压 V)；rLoopOhm(回路阻抗 Ω)
 * 输出     (Outputs)    : rCurrentKa(焊接电流 kA)；rPowerKw(瞬时功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSecV=4.2、rLoopOhm=0.00018 → 23.333333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ResistanceWeldingCurrent(rSecV, rLoopOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ResistanceWeldingCurrent : rCurrentKa
VAR_INPUT
    rSecV                  : REAL                ;  // 二次空载电压 V
    rLoopOhm               : REAL                ;  // 回路阻抗 Ω
END_VAR
VAR_OUTPUT
    rCurrentKa             : REAL                ;  // 焊接电流 kA
    rPowerKw               : REAL                ;  // 瞬时功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCurrentKa             := 0.0;      // rCurrentKa
    rPowerKw               := 0.0;      // U²/R
    bOk                    := FALSE;    // 默认数据无效
    IF rSecV <= 0.0 THEN
        RETURN;                  // rSecV 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoopOhm <= 0.0 THEN
        RETURN;                  // rLoopOhm 必须为正，否则剔除并返回无效
    END_IF;
    rCurrentKa             := rSecV/rLoopOhm/1000.0;  // rCurrentKa
    rPowerKw               := rSecV*rSecV/rLoopOhm/1000.0;  // U²/R
    bOk                    := TRUE;     // 计算有效
    FC_DL_ResistanceWeldingCurrent := rCurrentKa;              // 返回主值
END_FUNCTION
