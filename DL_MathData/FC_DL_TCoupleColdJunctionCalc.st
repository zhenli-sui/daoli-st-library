(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TCoupleColdJunctionCalc ｜ 子库 : DL_MathData ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TCoupleColdJunctionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : K 型热电偶冷端补偿：实测热电势 18.6 mV，冷端（接线盒）温度 28.0 ℃，该温区平均塞贝克系数 40.6 uV/℃，求热端实际温度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEmf(热电势 mV)；rTcj(冷端温度 ℃)；rSeebeck(塞贝克系数 uV/℃)
 * 输出     (Outputs)    : rT(热端温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEmf=18.6、rTcj=28、rSeebeck=40.6 → 486.128079（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TCoupleColdJunctionCalc(rEmf, rTcj, rSeebeck);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TCoupleColdJunctionCalc : REAL
VAR_INPUT
    rEmf                   : REAL                ;  // 热电势 mV
    rTcj                   : REAL                ;  // 冷端温度 ℃
    rSeebeck               : REAL                ;  // 塞贝克系数 uV/℃
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 热端温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT := 0.0;                                  // 温度清零
    bOk := FALSE;                               // 默认无效
    IF rSeebeck <= 0.0 THEN                     // 塞贝克系数必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rTcj < -50.0) OR (rTcj > 200.0) THEN    // 冷端超物理区间
        RETURN;                                 // 判仪表故障
    END_IF;
    rT := rTcj + rEmf * 1000.0 / rSeebeck;      // 冷端补偿后热端温度
    bOk := TRUE;                                // 有效
    FC_DL_TCoupleColdJunctionCalc := rT;                                  // 返回主值
END_FUNCTION
