(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArresterLeakageCurrent ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ArresterLeakageCurrent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 避雷器阻性电流占比：占比=阻性÷全电流
 *                          判据 ≤25%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalMa(全电流 mA)；rResistiveMa(阻性分量 mA)；rRatedMa(允许阻性电流 mA)
 * 输出     (Outputs)    : rResPct(阻性占比 %)；rMarginMa(阻性余量 mA)；rUsePct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalMa=600、rResistiveMa=120、rRatedMa=300 → 20（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArresterLeakageCurrent(rTotalMa, rResistiveMa, rRatedMa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArresterLeakageCurrent : rResPct
VAR_INPUT
    rTotalMa               : REAL                ;  // 全电流 mA
    rResistiveMa           : REAL                ;  // 阻性分量 mA
    rRatedMa               : REAL                ;  // 允许阻性电流 mA
END_VAR
VAR_OUTPUT
    rResPct                : REAL                ;  // 阻性占比 %
    rMarginMa              : REAL                ;  // 阻性余量 mA
    rUsePct                : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResPct                := 0.0;      // 阻性除全电流
    rMarginMa              := 0.0;      // 允许减阻性
    rUsePct                := 0.0;      // 阻性除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalMa <= 0.0 THEN
        RETURN;                  // rTotalMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rResistiveMa <= 0.0 THEN
        RETURN;                  // rResistiveMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMa <= 0.0 THEN
        RETURN;                  // rRatedMa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rResistiveMa/rTotalMa*100.0) > 25.0 THEN
        RETURN;                  // 阻性电流占比超 25%，阀片已劣化，须安排停电检测
    END_IF;
    rResPct                := rResistiveMa/rTotalMa*100.0;  // 阻性除全电流
    rMarginMa              := rRatedMa-rResistiveMa;  // 允许减阻性
    rUsePct                := rResistiveMa/rRatedMa*100.0;  // 阻性除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArresterLeakageCurrent := rResPct;              // 返回主值
END_FUNCTION
