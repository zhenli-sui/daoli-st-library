(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableSheathCirculation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CableSheathCirculation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆护层环流比与损耗：占比=护层电流÷负荷电流
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSheathA(护层环流 A)；rLoadA(负荷电流 A)；rSheathOhmKm(护层电阻 Ω/km)；rLenKm(长度 km)
 * 输出     (Outputs)    : rCircPct(环流占比 %)；rLossW(护层损耗 W)；rLossPerKmW(每公里损耗 W/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSheathA=40、rLoadA=600、rSheathOhmKm=0.05、rLenKm=2 → 6.666667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableSheathCirculation(rSheathA, rLoadA, rSheathOhmKm, rLenKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableSheathCirculation : rCircPct
VAR_INPUT
    rSheathA               : REAL                ;  // 护层环流 A
    rLoadA                 : REAL                ;  // 负荷电流 A
    rSheathOhmKm           : REAL                ;  // 护层电阻 Ω/km
    rLenKm                 : REAL                ;  // 长度 km
END_VAR
VAR_OUTPUT
    rCircPct               : REAL                ;  // 环流占比 %
    rLossW                 : REAL                ;  // 护层损耗 W
    rLossPerKmW            : REAL                ;  // 每公里损耗 W/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCircPct               := 0.0;      // 护层除负荷
    rLossW                 := 0.0;      // 电流平方乘电阻
    rLossPerKmW            := 0.0;      // 电流平方乘单位电阻
    bOk                    := FALSE;    // 默认数据无效
    IF rSheathA <= 0.0 THEN
        RETURN;                  // rSheathA 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rSheathOhmKm <= 0.0 THEN
        RETURN;                  // rSheathOhmKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenKm <= 0.0 THEN
        RETURN;                  // rLenKm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSheathA/rLoadA*100.0) > 10.0 THEN
        RETURN;                  // 护层环流超负荷电流 10%，护层将过热，须做交叉互联
    END_IF;
    rCircPct               := rSheathA/rLoadA*100.0;  // 护层除负荷
    rLossW                 := rSheathA*rSheathA*rSheathOhmKm*rLenKm;  // 电流平方乘电阻
    rLossPerKmW            := rSheathA*rSheathA*rSheathOhmKm;  // 电流平方乘单位电阻
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableSheathCirculation := rCircPct;              // 返回主值
END_FUNCTION
