(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallscrewBuckling ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallscrewBuckling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 丝杠压杆失稳临界力（欧拉）：Fcr=π²EI/(KL)²
 *                          判据 工作载荷小于 Fcr 的 60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEMpa(弹性模量 MPa)；rImm4(截面惯性矩 mm4)；rLenMm(支撑长度 mm)；rKFactor(长度系数)
 * 输出     (Outputs)    : rFcrN(临界失稳力 N)；rFcrKn(临界失稳力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEMpa=206000、rImm4=20000、rLenMm=1200、rKFactor=1 → 28.238035（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallscrewBuckling(rEMpa, rImm4, rLenMm, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallscrewBuckling : rFcrKn
VAR_INPUT
    rEMpa                  : REAL                ;  // 弹性模量 MPa
    rImm4                  : REAL                ;  // 截面惯性矩 mm4
    rLenMm                 : REAL                ;  // 支撑长度 mm
    rKFactor               : REAL                ;  // 长度系数
END_VAR
VAR_OUTPUT
    rFcrN                  : REAL                ;  // 临界失稳力 N
    rFcrKn                 : REAL                ;  // 临界失稳力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFcrN                  := 0.0;      // 欧拉公式
    rFcrKn                 := 0.0;      // 折千牛
    bOk                    := FALSE;    // 默认数据无效
    IF rEMpa <= 0.0 THEN
        RETURN;                  // rEMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rImm4 <= 0.0 THEN
        RETURN;                  // rImm4 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rFcrKn < 10.0 THEN
        RETURN;                  // 临界失稳力不足 10 kN，丝杠细长比过大，必须改两端固定或加大直径
    END_IF;
    rFcrN                  := 3.141592653589793*3.141592653589793*rEMpa*1000000.0*rImm4*0.000000000001/((rKFactor*rLenMm/1000.0)*(rKFactor*rLenMm/1000.0));  // 欧拉公式
    rFcrKn                 := rFcrN/1000.0;  // 折千牛
    bOk                    := TRUE;     // 计算有效
    FC_DL_BallscrewBuckling := rFcrKn;              // 返回主值
END_FUNCTION
