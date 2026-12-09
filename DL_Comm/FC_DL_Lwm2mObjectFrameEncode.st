(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Lwm2mObjectFrameEncode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   LwM2M 对象实例帧编码。
 *   由对象 ID、实例 ID 与资源 ID 拼出紧凑 URI 路径帧，
 *   并在 URI 过长时给出截断标志。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OMA LwM2M 资源路径格式 /objectId/instanceId/resourceId
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 对象 ID 0..65535；实例 ID 0..65535；资源 ID 0..65535；路径缓冲长度 1..64
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iObjectId         : DINT ｜ 对象 ID
// [IN] iInstanceId       : DINT ｜ 实例 ID
// [IN] iResourceId       : DINT ｜ 资源 ID
// [OUT] sPath             : STRING ｜ 资源路径
// [OUT] bTrunc            : BOOL ｜ 路径被截断
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: path='/'+obj+'/'+inst+'/'+res
// 调用示例 / usage:
//   bOk := FC_DL_Lwm2mObjectFrameEncode(3, 0, 9, sPath, bTr, bOk2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Lwm2mObjectFrameEncode : BOOL
VAR_INPUT
    iObjectId   : DINT   ; // 对象 ID
    iInstanceId : DINT   ; // 实例 ID
    iResourceId : DINT   ; // 资源 ID

END_VAR
VAR_OUTPUT
    sPath       : STRING ; // 资源路径
    bTrunc      : BOOL   ; // 路径被截断
    bOk         : BOOL   ; // 参数合法

END_VAR
VAR
        iLen : DINT ;  // 当前路径长度
END_VAR
        sPath := '';
        bTrunc := FALSE;
        bOk := FALSE;
        IF (iObjectId < 0) OR (iObjectId > 65535) THEN
            RETURN;
        END_IF;
        IF (iInstanceId < 0) OR (iInstanceId > 65535) THEN
            RETURN;
        END_IF;
        IF (iResourceId < 0) OR (iResourceId > 65535) THEN
            RETURN;
        END_IF;
        sPath := CONCAT(sPath, '/');
        sPath := CONCAT(sPath, DINT_TO_STRING(iObjectId));
        sPath := CONCAT(sPath, '/');
        sPath := CONCAT(sPath, DINT_TO_STRING(iInstanceId));
        sPath := CONCAT(sPath, '/');
        sPath := CONCAT(sPath, DINT_TO_STRING(iResourceId));
        (* 路径超 64 字符视为超出缓冲，截断到缓冲长度并置标志 *)
        iLen := LEN(sPath);
        IF iLen > 64 THEN
            sPath := LEFT(sPath, 64);
            bTrunc := TRUE;
        END_IF;
        bOk := TRUE;
        FC_DL_Lwm2mObjectFrameEncode := TRUE;
END_FUNCTION
