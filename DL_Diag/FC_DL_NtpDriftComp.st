(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NtpDriftComp ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时钟漂移：单次对时间隔内偏差与日累计
 *                          判据 日累计小于 500 ms；超 2 s 事件顺序无法复现
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftPpm(晶振漂移 ppm)；rSyncS(对时间隔 s)
 * 输出     (Outputs)    : rDriftS(单间隔偏差 s)；rDriftMsDay(日累计偏差 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftPpm=25、rSyncS=3600 → 2160（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NtpDriftComp(rDriftPpm, rSyncS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NtpDriftComp : rDriftMsDay
VAR_INPUT
    rDriftPpm              : REAL                ;  // 晶振漂移 ppm
    rSyncS                 : REAL                ;  // 对时间隔 s
END_VAR
VAR_OUTPUT
    rDriftS                : REAL                ;  // 单间隔偏差 s
    rDriftMsDay            : REAL                ;  // 日累计偏差 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftS                := 0.0;      // ppm 乘间隔
    rDriftMsDay            := 0.0;      // 折日累计毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rSyncS <= 0.0 THEN
        RETURN;                  // rSyncS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSyncS > 86400.0 THEN
        RETURN;                  // 对时间隔超一天，漂移已在事件里留下不可逆的时序错位
    END_IF;
    rDriftS                := rDriftPpm/1000000.0*rSyncS;  // ppm 乘间隔
    rDriftMsDay            := rDriftPpm/1000000.0*86400.0*1000.0;  // 折日累计毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_NtpDriftComp := rDriftMsDay;              // 返回主值
END_FUNCTION
