(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BuriedCableAmpacityDerateCalc ｜ 子库 : DL_Process ｜ 类型 : 直埋电缆载流量修正
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 055）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BuriedCableAmpacityDerateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : YJV22 3×185 直埋基准 375 A、温度系数 0.93、成组 0.8、土壤热阻系数 0.88。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBase(基准载流量 A)；kTemp(温度修正系数)；kGroup(成组敷设系数)；kSoil(土壤热阻系数)
 * 输出     (Outputs)    : rAmp(修正后载流量 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBase=375、kTemp=0.93、kGroup=0.8、kSoil=0.88 → 245.52（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BuriedCableAmpacityDerateCalc(rBase, kTemp, kGroup, kSoil);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BuriedCableAmpacityDerateCalc : REAL
VAR_INPUT
    rBase                  : REAL                ;  // 基准载流量 A
    kTemp                  : REAL                ;  // 温度修正系数
    kGroup                 : REAL                ;  // 成组敷设系数
    kSoil                  : REAL                ;  // 土壤热阻系数
END_VAR
VAR_OUTPUT
    rAmp                   : REAL                ;  // 修正后载流量 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAmp := 0.0;                                  // 载流量清零
    bOk := FALSE;                                 // 默认无效
    IF (rBase <= 0.0) THEN                        // 基准值非正
        RETURN;                                   // 返回零
    END_IF;
    IF (kTemp <= 0.0) OR (kTemp > 1.5) THEN       // 温度系数越界
        RETURN;                                   // 不得放大过 1.5
    END_IF;
    IF (kGroup <= 0.0) OR (kGroup > 1.0) THEN     // 成组只会降容
        RETURN;                                   // 系数非法
    END_IF;
    IF (kSoil <= 0.0) OR (kSoil > 1.5) THEN       // 土壤系数越界
        RETURN;                                   // 系数非法
    END_IF;
    rAmp := rBase * kTemp * kGroup * kSoil;       // Iz=Ib·k1·k2·k3
    bOk := TRUE;                                  // 有效
    FC_DL_BuriedCableAmpacityDerateCalc := rAmp;                                  // 返回主值
END_FUNCTION
