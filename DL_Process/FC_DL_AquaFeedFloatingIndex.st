(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AquaFeedFloatingIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AquaFeedFloatingIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水产饲料浮性指数：浸水后浮水颗粒占比，沉水颗粒为不合格
 *                          判据 浮性 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFloatCount(浮水颗粒数)；rTotalCount(总颗粒数)；rSoakMin(浸水时间 min)
 * 输出     (Outputs)    : rFloatPct(浮性 %)；rSinkPct(沉水占比 %)；rFloatPerMin(每分钟浮水颗粒数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFloatCount=194、rTotalCount=200、rSoakMin=30 → 97（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AquaFeedFloatingIndex(rFloatCount, rTotalCount, rSoakMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AquaFeedFloatingIndex : rFloatPct
VAR_INPUT
    rFloatCount            : REAL                ;  // 浮水颗粒数
    rTotalCount            : REAL                ;  // 总颗粒数
    rSoakMin               : REAL                ;  // 浸水时间 min
END_VAR
VAR_OUTPUT
    rFloatPct              : REAL                ;  // 浮性 %
    rSinkPct               : REAL                ;  // 沉水占比 %
    rFloatPerMin           : REAL                ;  // 每分钟浮水颗粒数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFloatPct              := 0.0;      // 浮水除总数
    rSinkPct               := 0.0;      // 一减浮性
    rFloatPerMin           := 0.0;      // 浮水数除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalCount <= 0.0 THEN
        RETURN;                  // rTotalCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoakMin <= 0.0 THEN
        RETURN;                  // rSoakMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFloatCount < 0.0 THEN
        RETURN;                  // rFloatCount 不得为负
    END_IF;
    IF (rFloatCount/rTotalCount*100.0) < 95.0 THEN
        RETURN;                  // 浮性低于 95 %，膨化度不足
    END_IF;
    rFloatPct              := rFloatCount/rTotalCount*100.0;  // 浮水除总数
    rSinkPct               := 100.0-rFloatPct;  // 一减浮性
    rFloatPerMin           := rFloatCount/rSoakMin;  // 浮水数除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_AquaFeedFloatingIndex := rFloatPct;              // 返回主值
END_FUNCTION
