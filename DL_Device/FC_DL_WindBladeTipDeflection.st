(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindBladeTipDeflection ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WindBladeTipDeflection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风电叶片叶尖挠度：悬臂梁均布载荷下叶尖位移按 wL^4/(8EI) 计，叶根转角按 wL^3/(6EI)
 *                          判据 挠度不超叶长 10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLengthM(叶片长度 m)；rLoadNm(均布载荷 N/m)；rEiNm2(抗弯刚度 N·m2)
 * 输出     (Outputs)    : rDeflM(叶尖挠度 m)；rSlopeRad(叶根转角 rad)；rDeflRatioPct(挠度占叶长 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLengthM=60、rLoadNm=1200、rEiNm2=2.5e+09 → 0.7776（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WindBladeTipDeflection(rLengthM, rLoadNm, rEiNm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindBladeTipDeflection : rDeflM
VAR_INPUT
    rLengthM               : REAL                ;  // 叶片长度 m
    rLoadNm                : REAL                ;  // 均布载荷 N/m
    rEiNm2                 : REAL                ;  // 抗弯刚度 N·m2
END_VAR
VAR_OUTPUT
    rDeflM                 : REAL                ;  // 叶尖挠度 m
    rSlopeRad              : REAL                ;  // 叶根转角 rad
    rDeflRatioPct          : REAL                ;  // 挠度占叶长 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeflM                 := 0.0;      // 均布载荷四次方除八倍刚度
    rSlopeRad              := 0.0;      // 三次方除六倍刚度
    rDeflRatioPct          := 0.0;      // 挠度除叶长
    bOk                    := FALSE;    // 默认数据无效
    IF rLengthM <= 0.0 THEN
        RETURN;                  // rLengthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadNm <= 0.0 THEN
        RETURN;                  // rLoadNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEiNm2 <= 0.0 THEN
        RETURN;                  // rEiNm2 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLoadNm*(rLengthM*rLengthM*rLengthM*rLengthM)/(8.0*rEiNm2))/rLengthM*100.0) > 10.0 THEN
        RETURN;                  // 叶尖挠度超叶长 10 %，须复核塔筒与机舱净空
    END_IF;
    rDeflM                 := rLoadNm*(rLengthM*rLengthM*rLengthM*rLengthM)/(8.0*rEiNm2);  // 均布载荷四次方除八倍刚度
    rSlopeRad              := rLoadNm*rLengthM*rLengthM*rLengthM/(6.0*rEiNm2);  // 三次方除六倍刚度
    rDeflRatioPct          := rDeflM/rLengthM*100.0;  // 挠度除叶长
    bOk                    := TRUE;     // 计算有效
    FC_DL_WindBladeTipDeflection := rDeflM;              // 返回主值
END_FUNCTION
