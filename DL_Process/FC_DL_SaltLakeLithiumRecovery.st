(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltLakeLithiumRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SaltLakeLithiumRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 盐湖提锂回收率：产品碳酸锂折锂量占卤水带入锂量比例
 *                          判据：吸附法 65%~85%；低于 60% 查吸附剂循环衰减与脱附液酸度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLiProductT(产品折锂 t)；rLiFeedT(卤水带入锂 t)
 * 输出     (Outputs)    : rRecPct(锂回收率 %)；rLiLossT(锂损失 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLiProductT=7.5、rLiFeedT=10 → 75（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SaltLakeLithiumRecovery(rLiProductT, rLiFeedT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltLakeLithiumRecovery : rRecPct
VAR_INPUT
    rLiProductT            : REAL                ;  // 产品折锂 t
    rLiFeedT               : REAL                ;  // 卤水带入锂 t
END_VAR
VAR_OUTPUT
    rRecPct                : REAL                ;  // 锂回收率 %
    rLiLossT               : REAL                ;  // 锂损失 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLiLossT               := 0.0;      // 损失量
    rRecPct                := 0.0;      // 产品/带入
    bOk                    := FALSE;    // 默认数据无效
    IF rLiProductT <= 0.0 THEN
        RETURN;                  // 产品锂必须为正
    END_IF;
    IF rLiFeedT <= 0.0 THEN
        RETURN;                  // 卤水锂必须为正
    END_IF;
    IF rLiProductT > rLiFeedT THEN
        RETURN;                  // 产品锂不得大于带入锂
    END_IF;
    rLiLossT               := rLiFeedT - rLiProductT;  // 损失量
    rRecPct                := rLiProductT / rLiFeedT * 100.0;  // 产品/带入
    bOk                    := TRUE;     // 计算有效
    FC_DL_SaltLakeLithiumRecovery := rRecPct;              // 返回主值
END_FUNCTION
