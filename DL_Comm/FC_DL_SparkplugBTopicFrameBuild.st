(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SparkplugBTopicFrameBuild
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   Sparkplug B 主题帧组装。
 *   由命名空间、组标识、边缘节点标识与设备标识拼出主题分段，
 *   并按报文类型（NBIRTH/NDEATH/NDATA/DDATA）校验分段长度与空段。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Sparkplug B 规范主题格式 spBv1.0/group_id/message_type/edge_node_id/device_id
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 组标识 1..32 字符；边缘标识 1..32 字符；设备标识 0..32 字符；类型码 0..3
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] sGroup            : STRING ｜ 组标识
// [IN] sEdge             : STRING ｜ 边缘节点标识
// [IN] sDevice           : STRING ｜ 设备标识
// [IN] iTypeCode         : DINT ｜ 报文类型 0=NBIRTH 1=NDEATH 2=NDATA 3=DDATA
// [OUT] sTopic            : STRING ｜ 完整主题
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: spBv1.0/<group>/<type>/<edge>[/<device>]
// 调用示例 / usage:
//   bOk := FC_DL_SparkplugBTopicFrameBuild('G1', 'E01', 'D01', 3, sTopic);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SparkplugBTopicFrameBuild : BOOL
VAR_INPUT
    sGroup    : STRING ; // 组标识
    sEdge     : STRING ; // 边缘节点标识
    sDevice   : STRING ; // 设备标识
    iTypeCode : DINT   ; // 报文类型 0=NBIRTH 1=NDEATH 2=NDATA 3=DDATA

END_VAR
VAR_OUTPUT
    sTopic    : STRING ; // 完整主题
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        sType : STRING ;  // 报文类型段
END_VAR
        sTopic := '';
        bOk := FALSE;
        (* 分段长度超限或为空时拒绝组装，避免发非法主题 *)
        IF LEN(sGroup) = 0 THEN
            RETURN;
        END_IF;
        IF (LEN(sGroup) > 32) OR (LEN(sEdge) > 32) THEN
            RETURN;
        END_IF;
        IF LEN(sEdge) = 0 THEN
            RETURN;
        END_IF;
        IF (iTypeCode < 0) OR (iTypeCode > 3) THEN
            RETURN;
        END_IF;
        IF iTypeCode = 0 THEN
            sType := 'NBIRTH';
        ELSIF iTypeCode = 1 THEN
            sType := 'NDEATH';
        ELSIF iTypeCode = 2 THEN
            sType := 'NDATA';
        ELSE
            sType := 'DDATA';
        END_IF;
        (* 设备段仅在 DDATA 时必须存在，其余类型可省略 *)
        IF iTypeCode = 3 THEN
            IF LEN(sDevice) = 0 THEN
                RETURN;
            END_IF;
            sTopic := CONCAT('spBv1.0/', sGroup);
            sTopic := CONCAT(sTopic, '/');
            sTopic := CONCAT(sTopic, sType);
            sTopic := CONCAT(sTopic, '/');
            sTopic := CONCAT(sTopic, sEdge);
            sTopic := CONCAT(sTopic, '/');
            sTopic := CONCAT(sTopic, sDevice);
        ELSE
            sTopic := CONCAT('spBv1.0/', sGroup);
            sTopic := CONCAT(sTopic, '/');
            sTopic := CONCAT(sTopic, sType);
            sTopic := CONCAT(sTopic, '/');
            sTopic := CONCAT(sTopic, sEdge);
        END_IF;
        bOk := TRUE;
        FC_DL_SparkplugBTopicFrameBuild := TRUE;
END_FUNCTION
