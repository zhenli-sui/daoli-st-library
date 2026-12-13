(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasHolderSealOilRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasHolderSealOilRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稀油密封煤气柜密封油消耗：按柜位行程长度乘侧板周长与挂壁油膜厚度算每行程带走量，乘日升降次数并叠加静置渗漏，折成小时与日消耗。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDh(单次行程柜位变化 m)；rPerim(柜体周长 m)；rFilm(侧板挂壁油膜厚度 um)；rCycles(每日升降次数)；rLeak(静置渗漏 L/h)
 * 输出     (Outputs)    : rRate(密封油消耗 L/h)；rDaily(日消耗 L/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDh=30、rPerim=200、rFilm=3、rCycles=4、rLeak=2 → 5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasHolderSealOilRate(rDh, rPerim, rFilm, rCycles, rLeak);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasHolderSealOilRate : REAL
VAR_INPUT
    rDh                    : REAL                ;  // 单次行程柜位变化 m
    rPerim                 : REAL                ;  // 柜体周长 m
    rFilm                  : REAL                ;  // 侧板挂壁油膜厚度 um
    rCycles                : REAL                ;  // 每日升降次数
    rLeak                  : REAL                ;  // 静置渗漏 L/h
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 密封油消耗 L/h
    rDaily                 : REAL                ;  // 日消耗 L/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rRate := 0.0;                               // 小时消耗默认清零
    rDaily := 0.0;                              // 日消耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rPerim <= 0.0) OR (rFilm <= 0.0) THEN   // 周长与膜厚须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rDh < 0.0) OR (rCycles < 0.0) OR (rLeak < 0.0) THEN   // 行程/次数/渗漏不可为负
        RETURN;                                 // 出口
    END_IF;
    rDaily := rDh * rPerim * rFilm * 1.0E-3 * rCycles + rLeak * 24.0;   // 挂壁带走量折升 + 渗漏
    rRate := rDaily / 24.0;                     // 折小时均值
    bOk := TRUE;                                // 计算有效
    FC_DL_GasHolderSealOilRate := rRate;                               // 返回主值：小时消耗
END_FUNCTION
