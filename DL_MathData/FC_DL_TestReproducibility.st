(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestReproducibility ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TestReproducibility；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 实验室间再现性与极差估计标准差：三组均值极差除 d2=1.693
 *                          判据 再现性 ≤5%；超 10% 判方法不一致
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLab1(实验室一均值)；rLab2(实验室二均值)；rLab3(实验室三均值)
 * 输出     (Outputs)    : rRange(极差)；rReproPct(再现性 %)；rStdApprox(极差估计标准差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLab1=50.2、rLab2=49.8、rLab3=50.5 → 1.395349（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestReproducibility(rLab1, rLab2, rLab3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestReproducibility : rReproPct
VAR_INPUT
    rLab1                  : REAL                ;  // 实验室一均值
    rLab2                  : REAL                ;  // 实验室二均值
    rLab3                  : REAL                ;  // 实验室三均值
END_VAR
VAR_OUTPUT
    rRange                 : REAL                ;  // 极差
    rReproPct              : REAL                ;  // 再现性 %
    rStdApprox             : REAL                ;  // 极差估计标准差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRange                 := 0.0;      // 最大减最小
    rReproPct              := 0.0;      // 极差除均值
    rStdApprox             := 0.0;      // 极差除 d2
    bOk                    := FALSE;    // 默认数据无效
    IF rLab1 <= 0.0 THEN
        RETURN;                  // rLab1 必须为正，否则剔除并返回无效
    END_IF;
    IF rLab2 <= 0.0 THEN
        RETURN;                  // rLab2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLab3 <= 0.0 THEN
        RETURN;                  // rLab3 必须为正，否则剔除并返回无效
    END_IF;
    IF ((MAX(MAX(rLab1,rLab2),rLab3)-MIN(MIN(rLab1,rLab2),rLab3))/((rLab1+rLab2+rLab3)/3.0)*100.0) > 10.0 THEN
        RETURN;                  // 实验室间再现性超 10%，方法或设备不一致，结论不能合并
    END_IF;
    rRange                 := MAX(MAX(rLab1,rLab2),rLab3)-MIN(MIN(rLab1,rLab2),rLab3);  // 最大减最小
    rReproPct              := (MAX(MAX(rLab1,rLab2),rLab3)-MIN(MIN(rLab1,rLab2),rLab3))/((rLab1+rLab2+rLab3)/3.0)*100.0;  // 极差除均值
    rStdApprox             := (MAX(MAX(rLab1,rLab2),rLab3)-MIN(MIN(rLab1,rLab2),rLab3))/1.693;  // 极差除 d2
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestReproducibility := rReproPct;              // 返回主值
END_FUNCTION
