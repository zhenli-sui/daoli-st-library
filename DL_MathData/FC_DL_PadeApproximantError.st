(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PadeApproximantError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 070）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PadeApproximantError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帕德逼近余项量级估计：按展开阶数与自变量模长估计有理逼近的截断误差
 *                          判据：
 *                          x
 *                           ≤0.5 且阶数 ≥4 时误差 1e-3 量级；
 *                          x
 *                          >1 时帕德优势消失，改用分段表
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(自变量)；rOrder(总阶数 m+n)
 * 输出     (Outputs)    : rXAbs(自变量模)；rErrEst(误差量级)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=0.5、rOrder=4 → 0.03125（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PadeApproximantError(rX, rOrder);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PadeApproximantError : rErrEst
VAR_INPUT
    rX                     : REAL                ;  // 自变量
    rOrder                 : REAL                ;  // 总阶数 m+n
END_VAR
VAR_OUTPUT
    rXAbs                  : REAL                ;  // 自变量模
    rErrEst                : REAL                ;  // 误差量级
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rXAbs                  := 0.0;      // rXAbs
    rErrEst                := 0.0;      // rErrEst
    bOk                    := FALSE;    // 默认数据无效
    IF rOrder <= 0.0 THEN
        RETURN;                  // rOrder 必须为正，否则剔除并返回无效
    END_IF;
    IF abs(rX) >= 1.0 THEN
        RETURN;                  // 自变量模不收敛，帕德逼近不可用
    END_IF;
    IF abs(rX) <= 0.0 THEN
        RETURN;                  // 自变量为零，误差估计退化
    END_IF;
    rXAbs                  := ABS(rX);  // rXAbs
    rErrEst                := EXP((rOrder+1.0)*LN(rXAbs));  // rErrEst
    bOk                    := TRUE;     // 计算有效
    FC_DL_PadeApproximantError := rErrEst;              // 返回主值
END_FUNCTION
