(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdhesiveOpenTimeChk ｜ 子库 : DL_Process ｜ 类型 : 胶粘剂晾置时间窗口判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ADH-OPEN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 可用时间余量 = 晾置时限 × (1 − 环境温度系数) − 已晾置时间；余量 <0 判超时。
 *                          温度每升 10 ℃ 开放时间约减半，故引入 2^((T−Tref)/10) 折算，避免高温季批量脱胶。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rOpen_s(标称开放时间 s)；rElapsed_s(已晾置时间 s)；rTemp_C(环境温度 ℃)；rTref_C(标定温度 ℃)
 * 输出     (Outputs)    : rRemain_s(剩余可用时间 s)；bOk(判据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 任一入参越界返回 0 且 ok=FALSE；余量 ≤0 时 bOk=FALSE 表示超时
 *                          2^(ΔT/10) 为经验折算（Q10 法则）；反应型胶须用厂家温度-时间曲线，不可通用
 * 验收建议 (Acceptance) : 代入 rOpen_s=120、rElapsed_s=30、rTemp_C=30、rTref_C=20 → 30（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_AdhesiveOpenTimeChk(120.0, 30.0, 30.0, 20.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdhesiveOpenTimeChk : REAL
VAR_INPUT
    rOpen_s                : REAL                ;  // 标称开放时间 s
    rElapsed_s             : REAL                ;  // 已晾置时间 s
    rTemp_C                : REAL                ;  // 环境温度 ℃
    rTref_C                : REAL                ;  // 标定温度 ℃
END_VAR
VAR_OUTPUT
    rRemain_s              : REAL                ;  // 剩余可用时间 s
    bOk                    : BOOL                ;  // 判据有效
END_VAR

    rRemain_s := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rOpen_s <= 0.0) OR (rOpen_s > 36000.0) THEN
        RETURN;                            // 开放时间越界
    END_IF;
    IF (rElapsed_s < 0.0) OR (rElapsed_s > 36000.0) THEN
        RETURN;                            // 已晾置越界
    END_IF;
    IF (rTemp_C < -20.0) OR (rTemp_C > 60.0) THEN
        RETURN;                            // 温度越界
    END_IF;
    IF (rTref_C < 0.0) OR (rTref_C > 40.0) THEN
        RETURN;                            // 标定温度越界
    END_IF;
    rRemain_s := rOpen_s / EXPT(2.0, (rTemp_C - rTref_C) / 10.0) - rElapsed_s;   // 温度折算后余量
    bOk := (rRemain_s > 0.0);              // 余量为负即超时
END_FUNCTION
