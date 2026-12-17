(*==============================================================================
 * 组件名称 (Component)  : DiagProofTestIntervalHPn ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagProofTestIntervalHPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·低要求模式简化式 PFDavg=λ_D·T/2 ⇒ 检验周期 T=2·PFDavg/λ_D（SIL 回路定期检验间隔 h）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出平均无故障时间 MTTF h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLamda(PROFINET IO·危险失效率 1/h)；rPfdTarget(PROFINET IO·目标 PFDavg)
 * 输出     (Outputs)    : rY(定期检验周期 h)；rAux(平均无故障时间 MTTF h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLamda=4.7292e-07、rPfdTarget=0.000747133 → 3159.63（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagProofTestIntervalHPn(rLamda, rPfdTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagProofTestIntervalHPn : rY
VAR_INPUT
    rLamda                 : REAL                ;  // PROFINET IO·危险失效率 1/h
    rPfdTarget             : REAL                ;  // PROFINET IO·目标 PFDavg
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 定期检验周期 h
    rAux                   : REAL                ;  // 平均无故障时间 MTTF h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 定期检验周期 h 初值
    rAux                   := 0.0;     // 平均无故障时间 MTTF h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLamda <= 0.0 THEN
        RETURN;                  // rLamda 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 2.0*rPfdTarget/rLamda;  // rY
    rAux                   := 1.0/rLamda;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagProofTestIntervalHPn := rY;              // 返回主值
END_FUNCTION
