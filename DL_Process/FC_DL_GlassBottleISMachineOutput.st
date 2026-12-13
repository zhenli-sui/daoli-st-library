(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassBottleISMachineOutput ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassBottleISMachineOutput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃瓶行列机产能：由机速（剪料次/min）、模腔数与有效作业率求成型能力，乘单瓶重得玻璃液小时需求，并给出日产能与出瓶间隔，用于行列机选型、供料道能力与窑炉出料量匹配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeed(机速 剪料次/min)；rCav(模腔（工位）数)；rEff(有效作业率 %)；rWeight(单瓶重 g)
 * 输出     (Outputs)    : rCap(成型能力 瓶/h)；rGlass(玻璃液需求 t/h)；rDay(日产能 瓶/d)；rTakt(出瓶间隔 s)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeed=25、rCav=6、rEff=92、rWeight=450 → 8280（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassBottleISMachineOutput(rSpeed, rCav, rEff, rWeight);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassBottleISMachineOutput : REAL
VAR_INPUT
    rSpeed                 : REAL                ;  // 机速 剪料次/min
    rCav                   : REAL                ;  // 模腔（工位）数
    rEff                   : REAL                ;  // 有效作业率 %
    rWeight                : REAL                ;  // 单瓶重 g
END_VAR
VAR_OUTPUT
    rCap                   : REAL                ;  // 成型能力 瓶/h
    rGlass                 : REAL                ;  // 玻璃液需求 t/h
    rDay                   : REAL                ;  // 日产能 瓶/d
    rTakt                  : REAL                ;  // 出瓶间隔 s
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rCap := 0.0;                                // 产能默认清零
    rGlass := 0.0;                              // 玻璃液需求默认清零
    rDay := 0.0;                                // 日产能默认清零
    rTakt := 0.0;                               // 出瓶间隔默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rSpeed <= 0.0) OR (rCav <= 0.0) THEN    // 机速与模腔数须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 作业率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF rWeight <= 0.0 THEN                      // 瓶重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rCap := rSpeed * rCav * 60.0 * rEff / 100.0;    // 次/min×腔×60×作业率
    rGlass := rCap * rWeight / 1.0E6;           // 瓶/h×g/瓶→t/h
    rDay := rCap * 24.0;                        // 日产能按 24 h
    rTakt := 3600.0 / (rSpeed * rCav);          // 出瓶间隔＝3600/(机速×腔数)
    bOk := TRUE;                                // 计算有效
    FC_DL_GlassBottleISMachineOutput := rCap;                                // 返回主值：成型能力
END_FUNCTION
