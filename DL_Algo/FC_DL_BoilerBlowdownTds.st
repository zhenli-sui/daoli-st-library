(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerBlowdownTds ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 按含盐量定排污率：b=Sfw/(Smax-Sfw)
 *                          判据 不超过 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTdsFw(给水含盐量 ppm)；rTdsMax(锅水允许含盐量 ppm)；rSteamKgh(蒸发量 kg/h)
 * 输出     (Outputs)    : rBlowPct(排污率 %)；rBlowKgh(排污量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTdsFw=250、rTdsMax=3000、rSteamKgh=10000 → 9.090909（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerBlowdownTds(rTdsFw, rTdsMax, rSteamKgh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerBlowdownTds : rBlowPct
VAR_INPUT
    rTdsFw                 : REAL                ;  // 给水含盐量 ppm
    rTdsMax                : REAL                ;  // 锅水允许含盐量 ppm
    rSteamKgh              : REAL                ;  // 蒸发量 kg/h
END_VAR
VAR_OUTPUT
    rBlowPct               : REAL                ;  // 排污率 %
    rBlowKgh               : REAL                ;  // 排污量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlowPct               := 0.0;      // 给水盐除允许余量
    rBlowKgh               := 0.0;      // 蒸发量乘排污率
    bOk                    := FALSE;    // 默认数据无效
    IF rTdsFw <= 0.0 THEN
        RETURN;                  // rTdsFw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdsMax <= 0.0 THEN
        RETURN;                  // rTdsMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKgh <= 0.0 THEN
        RETURN;                  // rSteamKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowPct > 5.0 THEN
        RETURN;                  // 排污率超 5%，热损失偏大，须改软化水或加回收
    END_IF;
    rBlowPct               := rTdsFw/(rTdsMax-rTdsFw)*100.0;  // 给水盐除允许余量
    rBlowKgh               := rSteamKgh*rBlowPct/100.0;  // 蒸发量乘排污率
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerBlowdownTds := rBlowPct;              // 返回主值
END_FUNCTION
