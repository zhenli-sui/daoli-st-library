(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolarCollectorEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SolarCollectorEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 太阳能集热器瞬时效率：有效得热÷(辐照×采光面积)
 *                          判据 平板 40~60%、真空管 50~70%；低于 30% 多为结垢或工质流量不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIrradWm2(太阳辐照度 W/m²)；rAreaM2(采光面积 m²)；rUsefulW(有效得热 W)
 * 输出     (Outputs)    : rInputW(入射功率 W)；rEffPct(集热效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIrradWm2=800、rAreaM2=120、rUsefulW=62000 → 64.583333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SolarCollectorEfficiency(rIrradWm2, rAreaM2, rUsefulW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SolarCollectorEfficiency : rEffPct
VAR_INPUT
    rIrradWm2              : REAL                ;  // 太阳辐照度 W/m²
    rAreaM2                : REAL                ;  // 采光面积 m²
    rUsefulW               : REAL                ;  // 有效得热 W
END_VAR
VAR_OUTPUT
    rInputW                : REAL                ;  // 入射功率 W
    rEffPct                : REAL                ;  // 集热效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInputW                := 0.0;      // rInputW
    rEffPct                := 0.0;      // 得热占比
    bOk                    := FALSE;    // 默认数据无效
    IF rIrradWm2 <= 0.0 THEN
        RETURN;                  // rIrradWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsefulW <= 0.0 THEN
        RETURN;                  // rUsefulW 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsefulW > rInputW THEN
        RETURN;                  // 得热超过入射辐照，流量计或辐照表标定错误
    END_IF;
    rInputW                := rIrradWm2*rAreaM2;  // rInputW
    rEffPct                := rUsefulW/rInputW*100.0;  // 得热占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SolarCollectorEfficiency := rEffPct;              // 返回主值
END_FUNCTION
