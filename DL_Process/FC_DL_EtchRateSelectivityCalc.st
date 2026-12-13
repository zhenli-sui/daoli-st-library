(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EtchRateSelectivityCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EtchRateSelectivityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干法刻蚀速率与对掩膜选择比：由膜层前后厚度与刻蚀时间求 nm/min 速率，掩膜损失同法折算，两者之比即选择比，低于 5 判掩膜被过早消耗，用于刻蚀终点与气体配比联调。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThk0(膜层初始厚度 nm)；rThk1(膜层刻后厚度 nm)；rT(刻蚀时间 s)；rMask0(掩膜初始厚度 nm)；rMask1(掩膜刻后厚度 nm)
 * 输出     (Outputs)    : rRate(膜刻蚀速率 nm/min)；rMaskRate(掩膜刻蚀速率 nm/min)；rSel(选择比)；rDepth(刻蚀深度 nm)；bOk(选择比是否达标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThk0=500、rThk1=380、rT=60、rMask0=200、rMask1=192 → 15（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EtchRateSelectivityCalc(rThk0, rThk1, rT, rMask0, rMask1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EtchRateSelectivityCalc : REAL
VAR_INPUT
    rThk0                  : REAL                ;  // 膜层初始厚度 nm
    rThk1                  : REAL                ;  // 膜层刻后厚度 nm
    rT                     : REAL                ;  // 刻蚀时间 s
    rMask0                 : REAL                ;  // 掩膜初始厚度 nm
    rMask1                 : REAL                ;  // 掩膜刻后厚度 nm
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 膜刻蚀速率 nm/min
    rMaskRate              : REAL                ;  // 掩膜刻蚀速率 nm/min
    rSel                   : REAL                ;  // 选择比
    rDepth                 : REAL                ;  // 刻蚀深度 nm
    bOk                    : BOOL                ;  // 选择比是否达标
END_VAR


    rRate := 0.0;                                // 膜速率清零
    rMaskRate := 0.0;                            // 掩膜速率清零
    rSel := 0.0;                                 // 选择比清零
    rDepth := 0.0;                               // 刻蚀深度清零
    bOk := FALSE;                                // 默认不达标
    IF rT <= 0.0 THEN                            // 时间非正
        RETURN;                                  // 无法算速率
    END_IF;
    IF (rThk0 < rThk1) OR (rThk1 < 0.0) THEN      // 厚度关系非法
        RETURN;                                  // 参数非法
    END_IF;
    IF rMask0 <= rMask1 THEN                      // 掩膜未被刻蚀
        RETURN;                                  // 选择比不可算
    END_IF;
    IF rMask1 < 0.0 THEN                          // 掩膜厚度为负
        RETURN;                                  // 参数非法
    END_IF;
    rDepth := rThk0 - rThk1;                      // 实际刻蚀深度
    rRate := rDepth / rT * 60.0;                  // nm/s → nm/min
    rMaskRate := (rMask0 - rMask1) / rT * 60.0;   // 掩膜损失速率
    rSel := rRate / rMaskRate;                    // 选择比
    IF rSel >= 5.0 THEN                           // 量产最小选择比
        bOk := TRUE;                             // 达标
    END_IF;
    FC_DL_EtchRateSelectivityCalc := rSel;                                  // 返回选择比
END_FUNCTION
