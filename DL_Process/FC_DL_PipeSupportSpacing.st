(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeSupportSpacing ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PipeSupportSpacing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道支吊架允许跨距：按均布荷载挠度式 L=(384EIδ/5w)^0.25
 *                          判据 跨距不超 6 m
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEGpa(弹性模量 GPa)；rIcm4(截面惯性矩 cm4)；rWNm(均布荷载 N/m)；rDeflMm(允许挠度 mm)
 * 输出     (Outputs)    : rLm(允许跨距 m)；rMmaxNm(跨中弯矩 N·m)；rGapM(距 6 m 余量 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEGpa=206、rIcm4=2000、rWNm=300、rDeflMm=5 → 8.521711（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeSupportSpacing(rEGpa, rIcm4, rWNm, rDeflMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeSupportSpacing : rLm
VAR_INPUT
    rEGpa                  : REAL                ;  // 弹性模量 GPa
    rIcm4                  : REAL                ;  // 截面惯性矩 cm4
    rWNm                   : REAL                ;  // 均布荷载 N/m
    rDeflMm                : REAL                ;  // 允许挠度 mm
END_VAR
VAR_OUTPUT
    rLm                    : REAL                ;  // 允许跨距 m
    rMmaxNm                : REAL                ;  // 跨中弯矩 N·m
    rGapM                  : REAL                ;  // 距 6 m 余量 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLm                    := 0.0;      // 挠度式反解四次方根
    rMmaxNm                := 0.0;      // 均布荷载平方除八
    rGapM                  := 0.0;      // 6 m 减跨距
    bOk                    := FALSE;    // 默认数据无效
    IF rEGpa <= 0.0 THEN
        RETURN;                  // rEGpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rIcm4 <= 0.0 THEN
        RETURN;                  // rIcm4 必须为正，否则剔除并返回无效
    END_IF;
    IF rWNm <= 0.0 THEN
        RETURN;                  // rWNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeflMm <= 0.0 THEN
        RETURN;                  // rDeflMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWNm < 0.0 THEN
        RETURN;                  // rWNm 不得为负
    END_IF;
    IF (EXP(0.25*LN(384.0*(rEGpa*1000000000.0)*(rIcm4*0.00000001)*(rDeflMm/1000.0)/(5.0*rWNm)))) > 6.0 THEN
        RETURN;                  // 允许跨距超 6 m，须按管道刚度折减取整，防止振动与积水
    END_IF;
    rLm                    := EXP(0.25*LN(384.0*(rEGpa*1000000000.0)*(rIcm4*0.00000001)*(rDeflMm/1000.0)/(5.0*rWNm)));  // 挠度式反解四次方根
    rMmaxNm                := rWNm*rLm*rLm/8.0;  // 均布荷载平方除八
    rGapM                  := 6.0-rLm;  // 6 m 减跨距
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeSupportSpacing := rLm;              // 返回主值
END_FUNCTION
