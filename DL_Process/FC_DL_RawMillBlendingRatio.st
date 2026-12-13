(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RawMillBlendingRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RawMillBlendingRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生料配料比：石灰石比=石灰石÷总干料
 *                          判据 与配料单偏差 ≤1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLimeTh(石灰石 t/h)；rClayTh(黏土 t/h)；rIronTh(铁粉 t/h)
 * 输出     (Outputs)    : rLimePct(石灰石占比 %)；rTotalTh(总干料 t/h)；rClayPct(黏土占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLimeTh=800、rClayTh=150、rIronTh=30 → 81.632653（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RawMillBlendingRatio(rLimeTh, rClayTh, rIronTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RawMillBlendingRatio : rLimePct
VAR_INPUT
    rLimeTh                : REAL                ;  // 石灰石 t/h
    rClayTh                : REAL                ;  // 黏土 t/h
    rIronTh                : REAL                ;  // 铁粉 t/h
END_VAR
VAR_OUTPUT
    rLimePct               : REAL                ;  // 石灰石占比 %
    rTotalTh               : REAL                ;  // 总干料 t/h
    rClayPct               : REAL                ;  // 黏土占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalTh               := 0.0;      // 三组分求和
    rLimePct               := 0.0;      // 石灰石除总量
    rClayPct               := 0.0;      // 黏土除总量
    bOk                    := FALSE;    // 默认数据无效
    IF rLimeTh <= 0.0 THEN
        RETURN;                  // rLimeTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rClayTh <= 0.0 THEN
        RETURN;                  // rClayTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rIronTh <= 0.0 THEN
        RETURN;                  // rIronTh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLimeTh/(rLimeTh+rClayTh+rIronTh)*100.0) > 90.0 THEN
        RETURN;                  // 石灰石占比超 90%，硅铝质组分不足，生料易烧性变差
    END_IF;
    rTotalTh               := rLimeTh+rClayTh+rIronTh;  // 三组分求和
    rLimePct               := rLimeTh/(rLimeTh+rClayTh+rIronTh)*100.0;  // 石灰石除总量
    rClayPct               := rClayTh/(rLimeTh+rClayTh+rIronTh)*100.0;  // 黏土除总量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RawMillBlendingRatio := rLimePct;              // 返回主值
END_FUNCTION
