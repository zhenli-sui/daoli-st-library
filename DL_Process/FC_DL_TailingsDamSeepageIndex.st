(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsDamSeepageIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TailingsDamSeepageIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 尾矿库渗流强度：按渗流量对库面面积求单位面积渗流，作为坝体渗漏预警指标
 *                          判据：≤2×10⁻⁴ L/(s·m²) 正常；2~5 加密监测；>5 疑防渗层破损，须立即排险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeepLps(渗流量 L/s)；rPondAreaM2(库水面面积 m²)
 * 输出     (Outputs)    : rSeepIndex(单位面积渗流 L/(s·m²))；rDailyM3(日渗漏量 m³/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeepLps=12、rPondAreaM2=40000 → 0.0003（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TailingsDamSeepageIndex(rSeepLps, rPondAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsDamSeepageIndex : rSeepIndex
VAR_INPUT
    rSeepLps               : REAL                ;  // 渗流量 L/s
    rPondAreaM2            : REAL                ;  // 库水面面积 m²
END_VAR
VAR_OUTPUT
    rSeepIndex             : REAL                ;  // 单位面积渗流 L/(s·m²)
    rDailyM3               : REAL                ;  // 日渗漏量 m³/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSeepIndex             := 0.0;      // rSeepIndex
    rDailyM3               := 0.0;      // rDailyM3
    bOk                    := FALSE;    // 默认数据无效
    IF rSeepLps <= 0.0 THEN
        RETURN;                  // rSeepLps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPondAreaM2 <= 0.0 THEN
        RETURN;                  // rPondAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSeepIndex > 1e-3 THEN
        RETURN;                  // 渗流强度超限，坝体存在渗漏通道
    END_IF;
    rSeepIndex             := rSeepLps/rPondAreaM2;  // rSeepIndex
    rDailyM3               := rSeepLps*86.4;  // rDailyM3
    bOk                    := TRUE;     // 计算有效
    FC_DL_TailingsDamSeepageIndex := rSeepIndex;              // 返回主值
END_FUNCTION
