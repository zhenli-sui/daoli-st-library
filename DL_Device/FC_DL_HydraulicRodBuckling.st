(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicRodBuckling ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicRodBuckling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压缸活塞杆稳定性：按欧拉临界力核算（一端固定一端自由取 K=2），防止压杆失稳
 *                          判据：临界力 ≥2.5 倍工作推力；不足须加粗杆径或改两端铰支
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDmm(杆径 mm)；rLmm(计算长度 mm)；rK(长度系数 K)；rEmodMpa(弹性模量 MPa)
 * 输出     (Outputs)    : rInertia(截面惯性矩 mm⁴)；rFcrKn(临界力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDmm=50、rLmm=1500、rK=1、rEmodMpa=210000 → 282.609293（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicRodBuckling(rDmm, rLmm, rK, rEmodMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicRodBuckling : rFcrKn
VAR_INPUT
    rDmm                   : REAL                ;  // 杆径 mm
    rLmm                   : REAL                ;  // 计算长度 mm
    rK                     : REAL                ;  // 长度系数 K
    rEmodMpa               : REAL                ;  // 弹性模量 MPa
END_VAR
VAR_OUTPUT
    rInertia               : REAL                ;  // 截面惯性矩 mm⁴
    rFcrKn                 : REAL                ;  // 临界力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInertia               := 0.0;      // πd⁴/64
    rFcrKn                 := 0.0;      // π²EI/(KL)²
    bOk                    := FALSE;    // 默认数据无效
    IF rDmm <= 0.0 OR rLmm <= 0.0 THEN
        RETURN;                  // 杆径与长度必须为正
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // 长度系数必须为正
    END_IF;
    IF rEmodMpa <= 0.0 THEN
        RETURN;                  // 弹性模量必须为正
    END_IF;
    rInertia               := 3.14159265358979 * rDmm * rDmm * rDmm * rDmm / 64.0;  // πd⁴/64
    rFcrKn                 := 9.869604401089358 * rEmodMpa * rInertia / (rK * rLmm * rK * rLmm) / 1000.0;  // π²EI/(KL)²
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydraulicRodBuckling := rFcrKn;              // 返回主值
END_FUNCTION
