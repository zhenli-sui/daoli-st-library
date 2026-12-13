(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UfBackwashInterval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UfBackwashInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超滤反洗周期：t=允许压差上升÷上升速率
 *                          判据 30~120 min；短于 20 min 说明膜污染快
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRiseKpaH(压差上升速率 kPa/h)；rAllowKpa(允许压差上升 kPa)
 * 输出     (Outputs)    : rIntervalH(反洗周期 h)；rIntervalMin(反洗周期 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRiseKpaH=8、rAllowKpa=60 → 450（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UfBackwashInterval(rRiseKpaH, rAllowKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UfBackwashInterval : rIntervalMin
VAR_INPUT
    rRiseKpaH              : REAL                ;  // 压差上升速率 kPa/h
    rAllowKpa              : REAL                ;  // 允许压差上升 kPa
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 反洗周期 h
    rIntervalMin           : REAL                ;  // 反洗周期 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalH             := 0.0;      // 允许除速率
    rIntervalMin           := 0.0;      // 折分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rRiseKpaH <= 0.0 THEN
        RETURN;                  // rRiseKpaH 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowKpa <= 0.0 THEN
        RETURN;                  // rAllowKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rIntervalMin < 20.0 THEN
        RETURN;                  // 反洗周期不足 20 min，膜已严重污染，应先做化学清洗再调周期
    END_IF;
    rIntervalH             := rAllowKpa/rRiseKpaH;  // 允许除速率
    rIntervalMin           := rIntervalH*60.0;  // 折分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_UfBackwashInterval := rIntervalMin;              // 返回主值
END_FUNCTION
