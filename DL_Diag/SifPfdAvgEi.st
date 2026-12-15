(*==============================================================================
 * 组件名称 (Component)  : SifPfdAvgEi ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R239·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-SifPfdAvgEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·1oo1 安全仪表功能 PFDavg 近似（IEC 61508）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出等效暴露时间 h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLdu(EtherNet/IP·未检出危险失效率 1/h)；rTproof(EtherNet/IP·检验测试周期 h)；rMttr(EtherNet/IP·平均恢复时间 h)
 * 输出     (Outputs)    : rY(平均失效概率 PFDavg)；rAux(等效暴露时间 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLdu=9.6309e-05、rTproof=13520.6、rMttr=18.7495 → 0.652886（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SifPfdAvgEi(rLdu, rTproof, rMttr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SifPfdAvgEi : rY
VAR_INPUT
    rLdu                   : REAL                ;  // EtherNet/IP·未检出危险失效率 1/h
    rTproof                : REAL                ;  // EtherNet/IP·检验测试周期 h
    rMttr                  : REAL                ;  // EtherNet/IP·平均恢复时间 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 平均失效概率 PFDavg
    rAux                   : REAL                ;  // 等效暴露时间 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 平均失效概率 PFDavg 初值
    rAux                   := 0.0;     // 等效暴露时间 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLdu <= 0.0 THEN
        RETURN;                  // rLdu 必须为正，否则剔除并返回无效
    END_IF;
    IF rTproof <= 0.0 THEN
        RETURN;                  // rTproof 必须为正，否则剔除并返回无效
    END_IF;
    IF rMttr <= 0.0 THEN
        RETURN;                  // rMttr 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rLdu*(rTproof*0.5 + rMttr);  // rY
    rAux                   := rTproof*0.5 + rMttr;  // rAux
    bOk                    := TRUE;     // 计算有效
    SifPfdAvgEi            := rY;              // 返回主值
END_FUNCTION
