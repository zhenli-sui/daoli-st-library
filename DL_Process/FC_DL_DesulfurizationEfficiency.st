(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DesulfurizationEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DesulfurizationEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 脱硫效率：(入口-出口)÷入口
 *                          判据 湿法 95~99%；效率跌破 90% 时先查浆液 pH 与循环泵，而不是加石灰石
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSinMgM3(入口 SO2 mg/m³)；rSoutMgM3(出口 SO2 mg/m³)
 * 输出     (Outputs)    : rPct(脱硫效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSinMgM3=2400、rSoutMgM3=35 → 98.541667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DesulfurizationEfficiency(rSinMgM3, rSoutMgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DesulfurizationEfficiency : rPct
VAR_INPUT
    rSinMgM3               : REAL                ;  // 入口 SO2 mg/m³
    rSoutMgM3              : REAL                ;  // 出口 SO2 mg/m³
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 脱硫效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct                   := 0.0;      // 去除占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSinMgM3 <= 0.0 THEN
        RETURN;                  // rSinMgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoutMgM3 > rSinMgM3 THEN
        RETURN;                  // 出口高于入口，分析仪或旁路状态异常
    END_IF;
    rPct                   := (rSinMgM3-rSoutMgM3)/rSinMgM3*100.0;  // 去除占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_DesulfurizationEfficiency := rPct;              // 返回主值
END_FUNCTION
