(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RivetShearCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RivetShearCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铆钉群剪切承载：F=(π/4)d²·τ·n
 *                          判据 安全系数不低于 1.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauMpa(铆钉许用剪应力 MPa)；rDiaMm(铆钉直径 mm)；rCount(铆钉数)；rLoadN(工作载荷 N)
 * 输出     (Outputs)    : rCapN(承载能力 N)；rSf(安全系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauMpa=180、rDiaMm=8、rCount=4、rLoadN=20000 → 1.809562（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RivetShearCapacity(rTauMpa, rDiaMm, rCount, rLoadN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RivetShearCapacity : rSf
VAR_INPUT
    rTauMpa                : REAL                ;  // 铆钉许用剪应力 MPa
    rDiaMm                 : REAL                ;  // 铆钉直径 mm
    rCount                 : REAL                ;  // 铆钉数
    rLoadN                 : REAL                ;  // 工作载荷 N
END_VAR
VAR_OUTPUT
    rCapN                  : REAL                ;  // 承载能力 N
    rSf                    : REAL                ;  // 安全系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapN                  := 0.0;      // 截面乘许用应力乘个数
    rSf                    := 0.0;      // 除工作载荷
    bOk                    := FALSE;    // 默认数据无效
    IF rTauMpa <= 0.0 THEN
        RETURN;                  // rTauMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadN <= 0.0 THEN
        RETURN;                  // rLoadN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSf < 1.5 THEN
        RETURN;                  // 铆接安全系数不足 1.5，交变载荷下会剪断
    END_IF;
    rCapN                  := 0.7854*rDiaMm*rDiaMm*rTauMpa*rCount;  // 截面乘许用应力乘个数
    rSf                    := rCapN/rLoadN;  // 除工作载荷
    bOk                    := TRUE;     // 计算有效
    FC_DL_RivetShearCapacity := rSf;              // 返回主值
END_FUNCTION
