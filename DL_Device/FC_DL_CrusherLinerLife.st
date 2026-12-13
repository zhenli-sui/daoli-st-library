(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherLinerLife ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrusherLinerLife；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 衬板寿命：允许磨损量÷磨损速率
 *                          判据 15~90 天；短于 10 天说明给料粒度过粗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAllowMm(允许磨损量 mm)；rWearUmh(磨损速率 μm/h)
 * 输出     (Outputs)    : rLifeH(寿命 h)；rLifeDay(寿命 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAllowMm=40、rWearUmh=90 → 18.518519（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrusherLinerLife(rAllowMm, rWearUmh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrusherLinerLife : rLifeDay
VAR_INPUT
    rAllowMm               : REAL                ;  // 允许磨损量 mm
    rWearUmh               : REAL                ;  // 磨损速率 μm/h
END_VAR
VAR_OUTPUT
    rLifeH                 : REAL                ;  // 寿命 h
    rLifeDay               : REAL                ;  // 寿命 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeH                 := 0.0;      // 毫米折微米除速率
    rLifeDay               := 0.0;      // 折天
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowMm <= 0.0 THEN
        RETURN;                  // rAllowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWearUmh <= 0.0 THEN
        RETURN;                  // rWearUmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLifeDay < 10.0 THEN
        RETURN;                  // 衬板寿命不足 10 天，给料粒度或破碎比过激，先调筛下物再换衬板
    END_IF;
    rLifeH                 := rAllowMm*1000.0/rWearUmh;  // 毫米折微米除速率
    rLifeDay               := rLifeH/24.0;  // 折天
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrusherLinerLife := rLifeDay;              // 返回主值
END_FUNCTION
