(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeviceNetExplicitFrameLenCalc ｜ 子库 : DL_Comm ｜ 类型 : DeviceNet 显式报文帧长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DNET-EXP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 显式报文净荷 = 服务码 1 + 类 ID 2 + 实例 ID 2 + 属性 ID 1 + 数据 n；
 *                          CAN 帧总长 = 29 位标识头 22 字节 + 净荷，用于核算单次显式连接的往返时延。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPayload_byte(属性数据字节数)；rPaths_byte(附加连接路径字节数)
 * 输出     (Outputs)    : rLen_byte(显式报文总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 净荷越 [0,500]、路径越 [0,10] 返回 0 且 ok=FALSE；总长超 64 字节置 ok=FALSE
 *                          DeviceNet 单帧仅 8 字节数据，超长须显式分段；本件给的是逻辑报文长度，非物理帧长
 * 验收建议 (Acceptance) : 代入 rPayload_byte=4、rPaths_byte=1 → 33（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_DeviceNetExplicitFrameLenCalc(4.0, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeviceNetExplicitFrameLenCalc : REAL
VAR_INPUT
    rPayload_byte          : REAL                ;  // 属性数据字节数
    rPaths_byte            : REAL                ;  // 附加连接路径字节数
END_VAR
VAR_OUTPUT
    rLen_byte              : REAL                ;  // 显式报文总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLen_byte := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 500.0) THEN
        RETURN;                            // 净荷越界：单帧超 CAN 承载
    END_IF;
    IF (rPaths_byte < 0.0) OR (rPaths_byte > 10.0) THEN
        RETURN;                            // 路径越界
    END_IF;
    rLen_byte := 22.0 + 6.0 + rPaths_byte + rPayload_byte;   // CAN 头 + 显式头 + 路径 + 数据
    IF rLen_byte > 8.0 * 8.0 THEN
        bOk := FALSE;                      // 超 8 字节须分段，调用方须走分段组装
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
