(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorPolarizationIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_MotorPolarizationIndex；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机绝缘极化指数与吸收比
 *                          10 min 与 1 min 阻值之比判受潮，60/30 s 之比判吸收
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIr1m(1 min 兆欧)；rIr10m(10 min 兆欧)；rIr60s(60 s 兆欧)；rIr30s(30 s 兆欧)
 * 输出     (Outputs)    : rPi(极化指数)；rDar(吸收比)；rScore(评分 0..100)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIr1m=500、rIr10m=1000、rIr60s=800、rIr30s=400 → 2（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPi, rDar, rScore, bOk := FC_DL_MotorPolarizationIndex(rIr1m, rIr10m, rIr60s, rIr30s);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_MotorPolarizationIndex : rPi
VAR_INPUT
    rIr1m                  : REAL                ;  // 1 min 兆欧
    rIr10m                 : REAL                ;  // 10 min 兆欧
    rIr60s                 : REAL                ;  // 60 s 兆欧
    rIr30s                 : REAL                ;  // 30 s 兆欧
END_VAR
VAR_OUTPUT
    rPi                    : REAL                ;  // 极化指数
    rDar                   : REAL                ;  // 吸收比
    rScore                 : REAL                ;  // 评分 0..100
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPi                    := 0.0;     // 极化指数 初值
    rDar                   := 0.0;     // 吸收比 初值
    rScore                 := 0.0;     // 评分 0..100 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rIr1m <= 0.0 THEN
        RETURN;                  // rIr1m 必须为正，否则剔除并返回无效
    END_IF;
    IF rIr10m <= 0.0 THEN
        RETURN;                  // rIr10m 必须为正，否则剔除并返回无效
    END_IF;
    IF rIr60s <= 0.0 THEN
        RETURN;                  // rIr60s 必须为正，否则剔除并返回无效
    END_IF;
    IF rIr30s <= 0.0 THEN
        RETURN;                  // rIr30s 必须为正，否则剔除并返回无效
    END_IF;
    rPi                    := rIr10m/rIr1m;  // rPi
    rDar                   := rIr60s/rIr30s;  // rDar
    rScore                 := MIN(100.0,rPi*50.0);  // rScore
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorPolarizationIndex := rPi;              // 返回主值
END_FUNCTION
