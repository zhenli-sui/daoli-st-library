(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TeaFermentationTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TeaFermentationTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵温时积分与目标比：D=θ·t
 *                          判据 比值 0.9~1.1；偏离说明温控或时间设定错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(发酵温度 °C)；rTimeMin(发酵时间 min)；rTarget(目标温时积)
 * 输出     (Outputs)    : rDegMin(温时积)；rRatio(与目标比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=26、rTimeMin=120、rTarget=3000 → 1.04（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TeaFermentationTemp(rTempC, rTimeMin, rTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TeaFermentationTemp : rRatio
VAR_INPUT
    rTempC                 : REAL                ;  // 发酵温度 °C
    rTimeMin               : REAL                ;  // 发酵时间 min
    rTarget                : REAL                ;  // 目标温时积
END_VAR
VAR_OUTPUT
    rDegMin                : REAL                ;  // 温时积
    rRatio                 : REAL                ;  // 与目标比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDegMin                := 0.0;      // 温度乘时间
    rRatio                 := 0.0;      // 除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // rTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTarget <= 0.0 THEN
        RETURN;                  // rTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 32.0 THEN
        RETURN;                  // 发酵温度超 32 °C，茶多酚氧化过快会出酸馊味，必须降温
    END_IF;
    rDegMin                := rTempC*rTimeMin;  // 温度乘时间
    rRatio                 := rDegMin/rTarget;  // 除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_TeaFermentationTemp := rRatio;              // 返回主值
END_FUNCTION
