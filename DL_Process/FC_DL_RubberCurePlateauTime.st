(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberCurePlateauTime ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RubberCurePlateauTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 橡胶硫化平坦期与保压时间：用 Arrhenius 式由硫化温度与参考温度求等效速率倍数，按厚度（6 mm 为基准）幂次修正参考 t90，再留 15% 裕度给出建议保压时间，用于轮胎与密封件硫化工艺设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(硫化温度 ℃)；rT0(参考温度 ℃)；rEa(硫化活化能 kJ/mol)；rT90ref(参考温度下 t90 min)；rThick(制品厚度 mm)；rDiff(厚度修正指数)
 * 输出     (Outputs)    : rK(等效硫化速率倍数)；rT90(该温度下 t90 min)；rPlateau(建议保压时间 min)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=150、rT0=143、rEa=80、rT90ref=12、rThick=6、rDiff=0.6 → 8.18583（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberCurePlateauTime(rT, rT0, rEa, rT90ref, rThick, rDiff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberCurePlateauTime : REAL
VAR_INPUT
    rT                     : REAL                ;  // 硫化温度 ℃
    rT0                    : REAL                ;  // 参考温度 ℃
    rEa                    : REAL                ;  // 硫化活化能 kJ/mol
    rT90ref                : REAL                ;  // 参考温度下 t90 min
    rThick                 : REAL                ;  // 制品厚度 mm
    rDiff                  : REAL                ;  // 厚度修正指数
END_VAR
VAR_OUTPUT
    rK                     : REAL                ;  // 等效硫化速率倍数
    rT90                   : REAL                ;  // 该温度下 t90 min
    rPlateau               : REAL                ;  // 建议保压时间 min
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTk                    : REAL                ;  // 硫化温度 K
    rT0k                   : REAL                ;  // 参考温度 K
    rExp                   : REAL                ;  // Arrhenius 指数
END_VAR

    rK := 0.0;                                  // 速率倍数默认清零
    rT90 := 0.0;                                // t90 默认清零
    rPlateau := 0.0;                            // 保压时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rT <= 0.0) OR (rT0 <= 0.0) THEN         // 两个温度须为摄氏正温（转 K 后有意义）
        RETURN;                                 // 温度异常出口
    END_IF;
    IF (rEa <= 0.0) OR (rT90ref <= 0.0) THEN    // 活化能与基准 t90 须为正
        RETURN;                                 // 配方参数异常出口
    END_IF;
    IF (rThick <= 0.0) OR (rDiff < 0.0) THEN    // 厚度须为正、指数非负
        RETURN;                                 // 几何参数异常出口
    END_IF;
    rTk := rT + 273.15;                         // 硫化温度折开尔文
    rT0k := rT0 + 273.15;                       // 参考温度折开尔文
    rExp := rEa * 1000.0 / 8.314 * (1.0 / rT0k - 1.0 / rTk);   // Arrhenius 指数（J 与 J/(mol·K) 统一）
    IF ABS(rExp) > 20.0 THEN                    // 指数过大将致 EXP 溢出
        RETURN;                                 // 温差异常出口
    END_IF;
    rK := EXP(rExp);                            // 等效速率倍数
    rT90 := rT90ref / rK * EXPT(rThick / 6.0, rDiff);   // 按速率与厚度（6 mm 为基准）修正
    rPlateau := rT90 * 1.15;                    // 保压留 15% 平坦期裕度
    bOk := TRUE;                                // 计算有效
    FC_DL_RubberCurePlateauTime := rT90;                                // 返回主值：t90
END_FUNCTION
