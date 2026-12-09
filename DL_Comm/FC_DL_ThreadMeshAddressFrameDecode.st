(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThreadMeshAddressFrameDecode
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   Thread 网状地址帧解码。
 *   由 RLOC16 短地址与 ML-EID 前缀还原网状地址类型与路由标识，
 *   供工业网关判断地址是否可路由。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Thread 协议 RLOC16（16 位）编码规则：最高位为路由/子网标识
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : RLOC16 0..65535；Mesh-Local 前缀 0..65535；子网 ID 0..255
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] iRloc16           : DINT ｜ RLOC16 短地址
// [IN] iMlPrefix         : DINT ｜ Mesh-Local 前缀高 16 位
// [OUT] bRoutable         : BOOL ｜ 是否可路由地址
// [OUT] iRouterId         : DINT ｜ 路由器标识
// [OUT] iChildId          : DINT ｜ 子节点标识
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: RouterId=(RLOC16>>10)&0x3F；ChildId=RLOC16&0x3FF；可路由=ML前缀非零
// 调用示例 / usage:
//   bOk := FC_DL_ThreadMeshAddressFrameDecode(16#4400, 16#FD00, bRout, iR, iC);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ThreadMeshAddressFrameDecode : BOOL
VAR_INPUT
    iRloc16   : DINT   ; // RLOC16 短地址
    iMlPrefix : DINT   ; // Mesh-Local 前缀高 16 位

END_VAR
VAR_OUTPUT
    bRoutable : BOOL   ; // 是否可路由地址
    iRouterId : DINT   ; // 路由器标识
    iChildId  : DINT   ; // 子节点标识
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        iTmp : DINT ;  // 位拆分临时值
END_VAR
        bRoutable := FALSE;
        iRouterId := 0;
        iChildId := 0;
        bOk := FALSE;
        IF (iRloc16 < 0) OR (iRloc16 > 65535) THEN
            RETURN;
        END_IF;
        IF (iMlPrefix < 0) OR (iMlPrefix > 65535) THEN
            RETURN;
        END_IF;
        (* 路由器标识取高 6 位：先除 1024，再对 64 取余 *)
        iTmp := iRloc16 / 1024;
        iRouterId := iTmp - (iTmp / 64) * 64;
        (* 子节点标识取低 10 位：对 1024 取余 *)
        iChildId := iRloc16 - (iRloc16 / 1024) * 1024;
        (* Mesh-Local 前缀非零才构成可路由地址 *)
        bRoutable := iMlPrefix <> 0;
        bOk := TRUE;
        FC_DL_ThreadMeshAddressFrameDecode := TRUE;
END_FUNCTION
