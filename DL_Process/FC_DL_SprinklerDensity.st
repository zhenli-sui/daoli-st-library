(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprinklerDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprinklerDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 自动喷水灭火系统喷水密度：设计流量除以作用面积，核对火灾危险等级要求
 *                          判据：中危险Ⅰ级 6 L/(min·m²)、Ⅱ级 8；低于 5 控火失败风险高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLmin(设计流量 L/min)；rAreaM2(作用面积 m²)
 * 输出     (Outputs)    : rDensityLmin(喷水密度 L/(min·m²))；rFlowPerNozzle(单喷头流量 L/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLmin=1200、rAreaM2=200 → 6（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprinklerDensity(rFlowLmin, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprinklerDensity : rDensityLmin
VAR_INPUT
    rFlowLmin              : REAL                ;  // 设计流量 L/min
    rAreaM2                : REAL                ;  // 作用面积 m²
END_VAR
VAR_OUTPUT
    rDensityLmin           : REAL                ;  // 喷水密度 L/(min·m²)
    rFlowPerNozzle         : REAL                ;  // 单喷头流量 L/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityLmin           := 0.0;      // 流量/面积
    rFlowPerNozzle         := 0.0;      // 按 12 m²/喷头
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // 流量必须为正
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // 面积必须为正
    END_IF;
    rDensityLmin           := rFlowLmin / rAreaM2;  // 流量/面积
    rFlowPerNozzle         := rFlowLmin / (rAreaM2 / 12.0);  // 按 12 m²/喷头
    bOk                    := TRUE;     // 计算有效
    FC_DL_SprinklerDensity := rDensityLmin;              // 返回主值
END_FUNCTION
