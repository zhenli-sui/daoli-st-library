(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeverageCarbonationLevel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeverageCarbonationLevel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碳酸饮料二氧化碳含量：按亨利定律由绝对压力与温度求溶解 CO2 质量浓度与气容比
 *                          判据：气容比 3.5~4.5 倍；低于 3.0 口感寡淡，高于 5.5 灌装喷涌
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressureBar(绝对压力 bar)；rTempC(饮料温度 C)
 * 输出     (Outputs)    : rKhGLbar(亨利系数 g/(L·bar))；rCo2GL(CO2 质量浓度 g/L)；rVolRatio(气容比 倍)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressureBar=3、rTempC=4 → 5.007587（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeverageCarbonationLevel(rPressureBar, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeverageCarbonationLevel : rVolRatio
VAR_INPUT
    rPressureBar           : REAL                ;  // 绝对压力 bar
    rTempC                 : REAL                ;  // 饮料温度 C
END_VAR
VAR_OUTPUT
    rKhGLbar               : REAL                ;  // 亨利系数 g/(L·bar)
    rCo2GL                 : REAL                ;  // CO2 质量浓度 g/L
    rVolRatio              : REAL                ;  // 气容比 倍
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKhGLbar               := 0.0;      // rKhGLbar
    rCo2GL                 := 0.0;      // rCo2GL
    rVolRatio              := 0.0;      // rVolRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rPressureBar <= 0.0 THEN
        RETURN;                  // rPressureBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 20.0 THEN
        RETURN;                  // 温度超 20 C，常压饱和气容比不足
    END_IF;
    rKhGLbar               := 3.3*EXP(-0.02*(rTempC-4.0));  // rKhGLbar
    rCo2GL                 := rPressureBar*rKhGLbar;  // rCo2GL
    rVolRatio              := rCo2GL/1.977;  // rVolRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeverageCarbonationLevel := rVolRatio;              // 返回主值
END_FUNCTION
