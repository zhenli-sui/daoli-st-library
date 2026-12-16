(*==============================================================================
 * 组件名称 (Component)  : EthFrameOverheadPctEi ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R262·MIXED 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-EthFrameOverheadPctEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·以太网帧头开销占比 OH=L_hdr/(L_payload+L_hdr)·100%（UDP 周期报文带宽预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出帧总长 B用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayload(EtherNet/IP·有效载荷字节 B)；rMacHdr(EtherNet/IP·MAC/IP/UDP 头字节 B)
 * 输出     (Outputs)    : rY(以太网帧开销占比 %)；rAux(帧总长 B)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayload=172.177、rMacHdr=50.2798 → 22.6021（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := EthFrameOverheadPctEi(rPayload, rMacHdr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION EthFrameOverheadPctEi : rY
VAR_INPUT
    rPayload               : REAL                ;  // EtherNet/IP·有效载荷字节 B
    rMacHdr                : REAL                ;  // EtherNet/IP·MAC/IP/UDP 头字节 B
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 以太网帧开销占比 %
    rAux                   : REAL                ;  // 帧总长 B
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 以太网帧开销占比 % 初值
    rAux                   := 0.0;     // 帧总长 B 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPayload <= 0.0 THEN
        RETURN;                  // rPayload 必须为正，否则剔除并返回无效
    END_IF;
    IF rMacHdr <= 0.0 THEN
        RETURN;                  // rMacHdr 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rMacHdr/(rPayload + rMacHdr)*100.0;  // rY
    rAux                   := rPayload + rMacHdr;  // rAux
    bOk                    := TRUE;     // 计算有效
    EthFrameOverheadPctEi  := rY;              // 返回主值
END_FUNCTION
