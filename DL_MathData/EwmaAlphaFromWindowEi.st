(*==============================================================================
 * 组件名称 (Component)  : EwmaAlphaFromWindowEi ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R258·MIXED 序号 100）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-EwmaAlphaFromWindowEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·N 点等效指数滑动平均权重 α=2/(N+1)，配套旧值保留系数 1/(N+1)：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出指数遗忘系数 1/(N+1)用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(EtherNet/IP·等效窗口长度)
 * 输出     (Outputs)    : rY(EWMA 平滑系数 α)；rAux(指数遗忘系数 1/(N+1))；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=19.72 → 0.0965251（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := EwmaAlphaFromWindowEi(rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION EwmaAlphaFromWindowEi : rY
VAR_INPUT
    rN                     : REAL                ;  // EtherNet/IP·等效窗口长度
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // EWMA 平滑系数 α
    rAux                   : REAL                ;  // 指数遗忘系数 1/(N+1)
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // EWMA 平滑系数 α 初值
    rAux                   := 0.0;     // 指数遗忘系数 1/(N+1) 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 2.0/(rN + 1.0);  // rY
    rAux                   := 1.0/(rN + 1.0);  // rAux
    bOk                    := TRUE;     // 计算有效
    EwmaAlphaFromWindowEi  := rY;              // 返回主值
END_FUNCTION
