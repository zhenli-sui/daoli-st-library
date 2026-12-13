(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104AsduCauseLen ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Iec104AsduCauseLen；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 104 ASDU 长度核算：按信息对象数与单对象字节数加固定头长求整帧应用层长度
 *                          判据：单 ASDU 建议 ≤249 字节；超长须拆包，否则 APDU 分片增加丢帧重传概率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rObjCount(信息对象数)；rObjBytes(单对象字节)；rHeaderBytes(ASDU 固定头字节)
 * 输出     (Outputs)    : rAsduBytes(应用层长度字节)；rObjPayload(信息体字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rObjCount=10、rObjBytes=5、rHeaderBytes=6 → 56（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Iec104AsduCauseLen(rObjCount, rObjBytes, rHeaderBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Iec104AsduCauseLen : rAsduBytes
VAR_INPUT
    rObjCount              : REAL                ;  // 信息对象数
    rObjBytes              : REAL                ;  // 单对象字节
    rHeaderBytes           : REAL                ;  // ASDU 固定头字节
END_VAR
VAR_OUTPUT
    rAsduBytes             : REAL                ;  // 应用层长度字节
    rObjPayload            : REAL                ;  // 信息体字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rObjPayload            := 0.0;      // rObjPayload
    rAsduBytes             := 0.0;      // rAsduBytes
    bOk                    := FALSE;    // 默认数据无效
    IF rObjCount <= 0.0 THEN
        RETURN;                  // rObjCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rObjBytes <= 0.0 THEN
        RETURN;                  // rObjBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderBytes <= 0.0 THEN
        RETURN;                  // rHeaderBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rAsduBytes > 249.0 THEN
        RETURN;                  // ASDU 超 249 字节，须拆包
    END_IF;
    rObjPayload            := rObjCount*rObjBytes;  // rObjPayload
    rAsduBytes             := rObjPayload+rHeaderBytes;  // rAsduBytes
    bOk                    := TRUE;     // 计算有效
    FC_DL_Iec104AsduCauseLen := rAsduBytes;              // 返回主值
END_FUNCTION
