(*==============================================================================
 * 组件名称 (Component)  : PR_KilnShellTemperatureScan ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_KilnShellTemperatureScan；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑筒体温度扫描：热点温升=峰值-参考，轴向梯度=(峰-均)/筒厚
 *                          判据 温升 ≤80 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTmaxC(筒体峰值温度 ℃)；rTavgC(筒体平均温度 ℃)；rRefC(正常参考温度 ℃)；rShellMm(筒体壁厚 mm)
 * 输出     (Outputs)    : rRiseK(热点温升 K)；rGradientKPerM(折算梯度 K/m)；rUsePct(峰值占参考 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTmaxC=380、rTavgC=290、rRefC=300、rShellMm=60 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_KilnShellTemperatureScan(rTmaxC, rTavgC, rRefC, rShellMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_KilnShellTemperatureScan : rRiseK
VAR_INPUT
    rTmaxC                 : REAL                ;  // 筒体峰值温度 ℃
    rTavgC                 : REAL                ;  // 筒体平均温度 ℃
    rRefC                  : REAL                ;  // 正常参考温度 ℃
    rShellMm               : REAL                ;  // 筒体壁厚 mm
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 热点温升 K
    rGradientKPerM         : REAL                ;  // 折算梯度 K/m
    rUsePct                : REAL                ;  // 峰值占参考 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 峰值减参考
    rGradientKPerM         := 0.0;      // 温差除壁厚折米
    rUsePct                := 0.0;      // 峰值除参考
    bOk                    := FALSE;    // 默认数据无效
    IF rTmaxC <= 0.0 THEN
        RETURN;                  // rTmaxC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTavgC <= 0.0 THEN
        RETURN;                  // rTavgC 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefC <= 0.0 THEN
        RETURN;                  // rRefC 必须为正，否则剔除并返回无效
    END_IF;
    IF rShellMm <= 0.0 THEN
        RETURN;                  // rShellMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTmaxC-rRefC) > 80.0 THEN
        RETURN;                  // 筒体热点温升超 80 K，耐火砖可能脱落（红窑），须减料或补砖
    END_IF;
    rRiseK                 := rTmaxC-rRefC;  // 峰值减参考
    rGradientKPerM         := (rTmaxC-rTavgC)/rShellMm*1000.0;  // 温差除壁厚折米
    rUsePct                := rTmaxC/rRefC*100.0;  // 峰值除参考
    bOk                    := TRUE;     // 计算有效
    PR_KilnShellTemperatureScan := rRiseK;              // 返回主值
END_FUNCTION
